import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/data/dm_api.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

final dmApiProvider = Provider((ref) => DmApi(ref.watch(userClientProvider)));
final dmUnreadProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(dmApiProvider).unread(),
  retry: (_, _) => null,
);

typedef DmInboxQuery = ({DmInboxTab tab, String? cursor});
typedef DmInboxPage = ({
  DmPage<DmConversation> page,
  Map<String, DmPeer> peers,
});

final dmInboxProvider = FutureProvider.autoDispose
    .family<DmInboxPage, DmInboxQuery>((ref, query) async {
      final api = ref.watch(dmApiProvider);
      final page = await api.inbox(query.tab, query.cursor);
      // Resolve one deduplicated batch for each visible page; no per-row calls.
      final peers = await api.peers(page.items.map((item) => item.peerId));
      return (page: page, peers: peers);
    }, retry: (_, _) => null);

final dmDraftsProvider = NotifierProvider<DmDrafts, Map<String, DmDraft>>(
  DmDrafts.new,
);

class DmDrafts extends Notifier<Map<String, DmDraft>> {
  @override
  Map<String, DmDraft> build() {
    ref.watch(sessionProvider.select((value) => value.asData?.value));
    return {};
  }

  void set(String id, DmDraft draft) => state = {...state, id: draft};
  void clear(String id) => state = {...state}..remove(id);
}

final dmThreadProvider = Provider.autoDispose.family<DmThread, String>((
  ref,
  id,
) {
  final api = ref.watch(dmApiProvider);
  final thread = DmThread(
    api,
    id,
    roomApi: RoomApi(ref.watch(roomClientProvider)),
    onInboxChanged: () {
      if (!ref.mounted) return;
      ref.invalidate(dmInboxProvider);
      ref.invalidate(dmUnreadProvider);
    },
  );
  ref.onDispose(thread.dispose);
  ref.listen<bool>(
    readReceiptSharingProvider,
    (_, sharing) => thread.setReceiptSharing(sharing),
    fireImmediately: true,
  );
  ref.listen(inboxEventsProvider, (_, next) {
    final signal = next.asData?.value;
    if (signal == null) return;
    if (signal.refresh) {
      thread.clearPeerReceipt();
      thread.scheduleSync();
    } else if (signal.dmEvent case final event?) {
      final data = jsonDecode(event.data) as Map<String, dynamic>;
      if (data['conversationId'] == id) {
        if (event.name == 'DM_TYPING') {
          thread.showTyping(
            DateTime.tryParse(
              data['expiresAt'] is String ? data['expiresAt'] as String : '',
            ),
          );
        } else if (event.name == 'DM_READ') {
          thread.receivePeerReceipt(
            actor: data['actorId'],
            messageId: data['lastReadMessageId'],
            viewerId: ref.read(memberProfileProvider).asData?.value?.id,
          );
        } else {
          thread.scheduleSync();
        }
      }
    }
  });
  unawaited(thread.load());
  return thread;
});

/// One route-scoped history owner. Server watermarks reconcile transient SSE
/// loss, mutations, duplicates and retained-change gaps without a second stream.
class DmThread extends ChangeNotifier {
  DmThread(this.api, this.id, {required this.onInboxChanged, this.roomApi});
  final RoomApi? roomApi;
  final DmApi api;
  final String id;
  final VoidCallback onInboxChanged;
  DmConversation? conversation;
  DmPeer? peer;
  List<DmMessage> messages = [];
  String? nextCursor;
  int? sequence;
  Object? error;
  bool loading = true, loadingOlder = false, busy = false, typing = false;
  bool _disposed = false, _syncing = false, _syncAgain = false;
  Timer? _syncTimer, _typingTimer;
  DateTime? _lastTyping;
  String? _readInFlight;
  String? _readAcknowledged;
  bool _shareReceipts = false;
  String? _peerReceipt;

  String? get peerSeenMessageId =>
      _shareReceipts && conversation?.active == true ? _peerReceipt : null;

  void setReceiptSharing(bool enabled) {
    if (_disposed || enabled == _shareReceipts) return;
    _shareReceipts = enabled;
    if (!enabled) clearPeerReceipt();
  }

  void clearPeerReceipt() {
    if (_peerReceipt == null) return;
    _peerReceipt = null;
    _notify();
  }

  void receivePeerReceipt({
    required Object? actor,
    required Object? messageId,
    required String? viewerId,
  }) {
    final chat = conversation;
    if (_disposed ||
        !_shareReceipts ||
        chat?.active != true ||
        actor != chat!.peerId ||
        viewerId == null ||
        messageId is! String) {
      return;
    }
    final index = messages.indexWhere((message) => message.id == messageId);
    if (index < 0 ||
        messages[index].senderId != viewerId ||
        messages[index].deleted) {
      return;
    }
    final previous = messages.indexWhere(
      (message) => message.id == _peerReceipt,
    );
    if (previous >= 0 && previous <= index) return;
    _peerReceipt = messageId;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool get _invalid => _disposed;
  void _merge(Iterable<DmMessage> updates, [Set<String> hidden = const {}]) {
    final byId = {for (final message in messages) message.id: message};
    for (final message in updates) {
      if (message.conversationId == id) byId[message.id] = message;
    }
    for (final messageId in hidden) {
      byId.remove(messageId);
    }
    if (_peerReceipt != null && byId[_peerReceipt]?.deleted != false) {
      _peerReceipt = null;
    }
    messages = byId.values.toList()
      ..sort((a, b) {
        final time = b.createdAt.compareTo(a.createdAt);
        return time == 0 ? b.id.compareTo(a.id) : time;
      });
  }

  Future<void> load() async {
    if (_disposed) return;
    loading = true;
    error = null;
    _notify();
    try {
      final (summary, page) = await (
        api.conversation(id),
        api.messages(id),
      ).wait;
      final peers = await api.peers([summary.peerId]);
      if (_invalid) return;
      conversation = summary;
      if (!summary.active) _peerReceipt = null;
      peer = peers[summary.peerId];
      messages = [];
      _merge(page.items);
      nextCursor = page.nextCursor;
      sequence = page.sequence;
      _readAcknowledged = summary.lastReadMessageId;
    } catch (e) {
      if (!_invalid) {
        error = e;
        if (e is ApiFailure && [401, 403, 404].contains(e.status)) {
          messages = [];
          _peerReceipt = null;
          conversation = null;
          peer = null;
        }
      }
    } finally {
      if (!_invalid) {
        loading = false;
        _notify();
        if (_syncAgain) {
          _syncAgain = false;
          scheduleSync();
        }
      }
    }
  }

  Future<void> older() async {
    final cursor = nextCursor;
    if (_invalid ||
        loading ||
        loadingOlder ||
        _syncing ||
        busy ||
        cursor == null) {
      return;
    }
    loadingOlder = true;
    _notify();
    try {
      final page = await api.messages(id, cursor: cursor);
      if (_invalid) return;
      _merge(page.items);
      nextCursor = page.nextCursor;
      error = null;
    } catch (e) {
      if (!_invalid) error = e;
    } finally {
      if (!_invalid) {
        loadingOlder = false;
        _notify();
        if (_syncAgain) {
          _syncAgain = false;
          scheduleSync();
        }
      }
    }
  }

  void scheduleSync() {
    if (_invalid) return;
    if (loading || loadingOlder || busy || _syncing) {
      _syncAgain = true;
      return;
    }
    _syncTimer?.cancel();
    _syncTimer = Timer(
      const Duration(milliseconds: 150),
      () => unawaited(sync()),
    );
  }

  Future<void> sync() async {
    if (_invalid) return;
    if (loading || loadingOlder || busy || _syncing) {
      _syncAgain = true;
      return;
    }
    if (conversation == null || sequence == null) {
      await load();
      return;
    }
    _syncTimer?.cancel();
    _syncing = true;
    try {
      var after = sequence!;
      while (!_invalid) {
        final changes = await api.changes(id, after);
        if (_invalid) return;
        if (changes.resetRequired) {
          // Retention exceeded: use a fresh authoritative latest page, never
          // retain history the server can no longer reconcile.
          await load();
          return;
        }
        _merge(changes.updates, changes.hiddenIds);
        sequence = changes.sequence;
        if (!changes.hasMore) break;
        if (changes.sequence <= after) {
          throw const FormatException('Invalid DM change cursor');
        }
        after = changes.sequence;
      }
      final summary = await api.conversation(id);
      if (_invalid) return;
      conversation = summary;
      if (!summary.active) _peerReceipt = null;
      error = null;
    } catch (e) {
      if (!_invalid) {
        error = e;
        // Revoked access must remove previously displayed private content.
        if (e is ApiFailure && [401, 403, 404].contains(e.status)) {
          messages = [];
          _peerReceipt = null;
          conversation = null;
          peer = null;
        }
      }
    } finally {
      if (!_invalid) {
        _syncing = false;
        _notify();
        if (_syncAgain) {
          _syncAgain = false;
          scheduleSync();
        }
      }
    }
  }

  Future<bool> mutate(
    Future<void> Function() action, {
    bool inbox = true,
  }) async {
    if (_invalid || busy || loading) return false;
    busy = true;
    error = null;
    _notify();
    try {
      await action();
      if (_invalid) return false;
      if (inbox) onInboxChanged();
      return true;
    } catch (e) {
      if (!_invalid) error = e;
      return false;
    } finally {
      if (!_invalid) {
        busy = false;
        _notify();
        scheduleSync();
      }
    }
  }

  Future<bool> send(DmDraft draft, {void Function(DmDraft)? onUploaded}) =>
      mutate(() async {
        if (draft.inviteRoomId case final roomId?) {
          if (conversation?.active != true || roomApi == null) {
            throw const ApiFailure(403);
          }
          await roomApi!.inviteToChat(
            roomId,
            targetUserId: conversation!.peerId,
            conversationId: id,
            clientMessageId: draft.clientMsgId!,
          );
        } else {
          var prepared = draft;
          if (draft.kind == 'VOICE_NOTE' && draft.mediaObjectKey == null) {
            if (conversation?.active != true) throw const ApiFailure(403);
            prepared = await api.uploadVoice(id, draft);
            if (_invalid) return;
            // Persist the exact successful upload key before attempting POST. A
            // lost send response must never upload a different object on retry.
            onUploaded?.call(prepared);
          }
          if (_invalid) return;
          final message = await api.send(id, prepared);
          if (!_invalid) _merge([message]);
        }
      });

  Future<bool> decision(bool accept) =>
      mutate(() => api.requestDecision(id, accept: accept));
  Future<bool> edit(DmMessage message, String text) => mutate(() async {
    final updated = await api.edit(message.id, text);
    if (!_invalid) _merge([updated]);
  });
  Future<bool> remove(DmMessage message, bool everyone) => mutate(() async {
    await api.remove(message.id, everyone: everyone);
    if (!_invalid) _merge([], {message.id});
  });
  Future<bool> reaction(DmMessage message, String? emoji) =>
      mutate(() => api.react(id, message.id, emoji), inbox: false);
  Future<bool> report(DmMessage message, String reason) =>
      mutate(() => api.report(message.id, reason), inbox: false);
  Future<bool> mute(DateTime? until) => mutate(() => api.mute(id, until));
  Future<bool> archive(bool value) => mutate(() => api.archive(id, value));

  Future<void> markRead(
    String messageId, {
    bool shareIfEligible = false,
  }) async {
    if (_invalid ||
        _readInFlight != null ||
        _readAcknowledged == messageId ||
        conversation?.unreadCount == 0) {
      return;
    }
    _readInFlight = messageId;
    try {
      final newest = messages.firstOrNull;
      await api.read(
        id,
        messageId,
        shareReceipt:
            shareIfEligible &&
            _shareReceipts &&
            conversation?.active == true &&
            newest?.id == messageId &&
            newest?.senderId == conversation?.peerId &&
            newest?.deleted == false,
      );
      if (!_invalid) {
        _readAcknowledged = messageId;
        onInboxChanged();
      }
    } catch (_) {
      // An unconfirmed mark-read must not decrement the authoritative badge.
    } finally {
      _readInFlight = null;
    }
  }

  void sendTyping() {
    if (_invalid || conversation?.active != true || busy) return;
    final now = DateTime.now();
    if (_lastTyping != null &&
        now.difference(_lastTyping!) < const Duration(seconds: 4)) {
      return;
    }
    _lastTyping = now;
    unawaited(api.typing(id).catchError((Object _) {}));
  }

  void showTyping(DateTime? expires) {
    final remaining = expires?.difference(DateTime.now());
    if (_invalid || remaining == null || remaining.isNegative) return;
    _typingTimer?.cancel();
    typing = true;
    _notify();
    _typingTimer = Timer(remaining, () {
      typing = false;
      _notify();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _syncTimer?.cancel();
    _typingTimer?.cancel();
    super.dispose();
  }
}
