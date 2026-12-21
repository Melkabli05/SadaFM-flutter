import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/alert_presentation.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/live_alerts_view.dart';

class LiveAlertsScreen extends ConsumerStatefulWidget {
  const LiveAlertsScreen({super.key});

  @override
  ConsumerState<LiveAlertsScreen> createState() => _AlertsState();
}

class _AlertsState extends ConsumerState<LiveAlertsScreen>
    with RestorationMixin {
  final List<InboxCursor?> _cursors = [null];
  final RestorableString _filter = RestorableString('all');
  bool _busy = false, _openingChat = false;
  String? _openingRoom;
  AlertSwipe? _revealedAlert;
  final _relationshipBusy = <String>{};
  final _checkingRooms = <(String, String)>{};
  final _checkedRooms = <(String, String), (AlertRoomStatus, Timer)>{};

  @override
  String? get restorationId => 'live_alerts';

  NotificationFilter get _selectedFilter => switch (_filter.value) {
    'unread' => NotificationFilter.unread,
    'live' => NotificationFilter.live,
    'social' => NotificationFilter.social,
    _ => NotificationFilter.all,
  };

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_filter, 'filter');
    if (!NotificationFilter.values.any(
      (filter) => filter.name == _filter.value,
    )) {
      _filter.value = NotificationFilter.all.name;
    }
  }

  @override
  void dispose() {
    for (final (_, timer) in _checkedRooms.values) {
      timer.cancel();
    }
    _filter.dispose();
    super.dispose();
  }

  Future<void> _change(
    Future<void> Function(LiveInboxActions) operation, {
    bool cleared = false,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _revealedAlert = null;
    });
    try {
      await operation(ref.read(liveInboxActionsProvider));
      if (cleared && mounted) {
        setState(() => _cursors.removeRange(1, _cursors.length));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(inboxPageProvider);
        ref.invalidate(unreadCountProvider);
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _remove(InboxItem item) async {
    if (_busy) return;
    final approved = await confirmAction(
      context,
      context.l.removeAlertConfirm,
      action: context.l.remove,
      isDestructive: true,
    );
    if (!approved || !mounted) return;
    await _change((actions) => actions.remove(item.id));
  }

  Future<void> _clearHistory() async {
    if (_busy) return;
    final filter = _selectedFilter;
    final approved = await confirmAction(
      context,
      filter == NotificationFilter.all
          ? context.l.clearConfirm
          : context.l.alertClearCategory(alertFilterLabel(context, filter)),
      description: context.l.alertClearIncludesOlder,
      action: context.l.remove,
      isDestructive: true,
    );
    if (!approved || !mounted) return;
    await _change((actions) => actions.clearAll(filter), cleared: true);
  }

  void _retry() {
    for (final cursor in _cursors) {
      ref.invalidate(inboxPageProvider(cursor));
    }
    ref.invalidate(unreadCountProvider);
  }

  Future<void> _refresh() async {
    if (_busy) return;
    if (_cursors.length > 1) {
      setState(() => _cursors.removeRange(1, _cursors.length));
    }
    try {
      await Future.wait<void>([
        ref.refresh(inboxPageProvider(null).future).then<void>((_) {}),
        ref.refresh(unreadCountProvider.future).then<void>((_) {}),
      ]);
    } catch (_) {
      // Riverpod's error states keep the existing inline retry available.
    }
  }

  void _loadMore(InboxCursor cursor) {
    if (_cursors.contains(cursor)) return;
    setState(() => _cursors.add(cursor));
  }

  AlertRoomStatus _roomStatus(InboxItem item, LiveVoice voice) {
    final id = item.referenceId?.trim();
    if (!isRoomAlert(item) || id == null || id.isEmpty) {
      return AlertRoomStatus.unknown;
    }
    final live = ref.read(liveDirectoryProvider(null));
    final update = live.asData?.value;
    if (update?.closedRoomIds.contains(id) == true) {
      return AlertRoomStatus.ended;
    }
    final unavailable = voice.unavailableRoom;
    if (unavailable?.roomId == id) {
      return unavailable!.ended
          ? AlertRoomStatus.ended
          : AlertRoomStatus.unavailable;
    }
    final account = ref.read(sessionProvider).asData?.value;
    final checked = account == null ? null : _checkedRooms[(account, id)]?.$1;
    if (checked != null && checked != AlertRoomStatus.live) return checked;
    if (!live.isLoading &&
        !live.hasError &&
        update?.rooms.any((room) => room.id == id) == true) {
      return AlertRoomStatus.live;
    }
    return checked ?? AlertRoomStatus.unknown;
  }

  Future<void> _checkInvite(InboxItem item) async {
    final id = item.referenceId?.trim();
    final account = ref.read(sessionProvider).asData?.value;
    if (id == null || id.isEmpty || account == null) return;
    final key = (account, id);
    if (_checkingRooms.contains(key)) return;
    setState(() => _checkingRooms.add(key));
    try {
      final status = await checkInviteRoom(
        RoomApi(ref.read(roomClientProvider)),
        id,
      );
      if (!mounted || ref.read(sessionProvider).asData?.value != account) {
        return;
      }
      _checkedRooms.remove(key)?.$2.cancel();
      final expiry = Timer(const Duration(seconds: 30), () {
        if (mounted) setState(() => _checkedRooms.remove(key));
      });
      setState(() => _checkedRooms[key] = (status, expiry));
    } catch (error) {
      if (mounted &&
          ref.read(sessionProvider).asData?.value == account &&
          ModalRoute.of(context)?.isCurrent == true) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) setState(() => _checkingRooms.remove(key));
    }
  }

  AlertAction _action(InboxItem item, LiveVoice voice) {
    final id = item.referenceId?.trim();
    final account = ref.read(sessionProvider).asData?.value;
    final current = id != null && voice.roomId == id;
    return alertAction(
      item,
      room: _roomStatus(item, voice),
      checking:
          account != null &&
          id != null &&
          _checkingRooms.contains((account, id)),
      current:
          current &&
          (voice.connected || voice.reconnecting || voice.joined != null),
      joining:
          id != null &&
          (_openingRoom == id || (current && voice.busy && !voice.connected)),
    );
  }

  Future<void> _openItem(InboxItem item) async {
    final action = _action(item, ref.read(liveVoiceProvider));
    if (_busy ||
        action == AlertAction.none ||
        action == AlertAction.joining ||
        action == AlertAction.checkingRoom) {
      return;
    }
    if (action == AlertAction.checkRoom) {
      await _checkInvite(item);
      return;
    }
    final destination = item.destination;
    if (destination == null) return;
    if (action == AlertAction.profile && !_canOpenProfile(item)) return;
    if (action != AlertAction.profile && _openingRoom != null) return;
    if (!item.read) unawaited(_change((actions) => actions.read(item.id)));
    if (action == AlertAction.profile) {
      context.push(destination);
      return;
    }
    setState(() => _openingRoom = item.referenceId);
    try {
      await context.push(destination);
    } finally {
      if (mounted) setState(() => _openingRoom = null);
    }
  }

  Future<void> _messageSender(InboxItem item) async {
    final account = ref.read(sessionProvider).asData?.value;
    final viewer = ref.read(memberProfileProvider).asData?.value?.id;
    final actor = item.actorId?.trim();
    if (_busy ||
        _openingChat ||
        account == null ||
        actor == null ||
        !canMessageAlert(item, viewer) ||
        !_canOpenProfile(item)) {
      return;
    }

    final router = GoRouter.of(context);
    bool stillOnAlerts() =>
        mounted &&
        router.routerDelegate.currentConfiguration.uri.path == '/alerts' &&
        ref.read(sessionProvider).asData?.value == account &&
        ref.read(memberProfileProvider).asData?.value?.id == viewer &&
        ModalRoute.of(context)?.isCurrent == true;

    setState(() {
      _openingChat = true;
      _revealedAlert = null;
    });
    try {
      final chat = await ref.read(dmApiProvider).open(actor);
      if (!mounted || !stillOnAlerts()) return;
      if (chat.id.isEmpty || chat.peerId != actor) {
        throw const FormatException('Unexpected chat recipient');
      }
      unawaited(router.push<void>('/chat/${Uri.encodeComponent(chat.id)}'));
      ref.invalidate(dmInboxProvider);
      if (!item.read) {
        unawaited(_change((actions) => actions.read(item.id)));
      }
    } catch (error) {
      if (mounted && stillOnAlerts()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) setState(() => _openingChat = false);
    }
  }

  bool _canOpenProfile(InboxItem item) {
    final id = item.actorId;
    if (id == null || id.isEmpty) return false;
    if (item.type != 'NEW_FOLLOWER') return true;
    final failure = ref.read(memberRelationshipProvider(id)).error;
    return failure is! ApiFailure ||
        (failure.status != 403 && failure.status != 404);
  }

  Future<void> _setFollowing(InboxItem item, bool following) async {
    final id = item.actorId;
    if (id == null || _relationshipBusy.contains(id)) return;
    final known = ref.read(memberRelationshipProvider(id)).asData?.value;
    if (known == null ||
        known.following == following ||
        (following && !known.followsMe)) {
      return;
    }
    setState(() => _relationshipBusy.add(id));
    try {
      await ref
          .read(memberRelationshipActionsProvider)
          .setFollowing(id, following);
      if (mounted) {
        ref.invalidate(publicMemberProvider(id));
        ref.invalidate(memberPageProvider);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) setState(() => _relationshipBusy.remove(id));
    }
  }

  Future<void> _toggleLiveAlerts(InboxItem item, bool previous) async {
    final id = item.actorId;
    if (id == null || _relationshipBusy.contains(id)) return;
    final actions = ref.read(memberRelationshipActionsProvider);
    setState(() => _relationshipBusy.add(id));
    try {
      if (await actions.liveNotificationsMuted(id) != previous) return;
      await actions.setLiveNotificationsMuted(id, muted: !previous);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(alertLiveMuteProvider(id));
        setState(() => _relationshipBusy.remove(id));
      }
    }
  }

  void _openEmptyAction() {
    switch (_selectedFilter) {
      case NotificationFilter.unread:
        _setFilter(NotificationFilter.all);
      case NotificationFilter.live:
        context.go('/rooms');
      case NotificationFilter.all || NotificationFilter.social:
        context.go('/people');
    }
  }

  void _setFilter(NotificationFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() {
      _filter.value = filter.name;
      _revealedAlert = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pageStates = [
      for (final cursor in _cursors) ref.watch(inboxPageProvider(cursor)),
    ];
    final items = <InboxItem>[];
    final seen = <String>{};
    for (final state in pageStates) {
      for (final item in state.value?.items ?? const <InboxItem>[]) {
        if (seen.add(item.id)) items.add(item);
      }
    }

    Object? moreError;
    var isLoadingMore = false;

    for (final state in pageStates.skip(1)) {
      if (state.hasError) moreError = state.error;
      isLoadingMore = isLoadingMore || state.isLoading;
    }
    final candidate = pageStates.last.value?.next;
    final nextCursor = _cursors.contains(candidate) ? null : candidate;
    final loadMoreCursor = nextCursor;

    final stream = ref.watch(inboxEventsProvider);
    if (items.any(isRoomAlert)) ref.watch(liveDirectoryProvider(null));
    final voice = ref.watch(liveVoiceProvider);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final viewerId = ref.watch(
      memberProfileProvider.select((state) => state.asData?.value?.id),
    );
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) => LiveAlertsView(
        items: items,
        imageOrigin: imageOrigin,
        filter: _selectedFilter,
        unreadCount: ref.watch(unreadCountProvider).asData?.value,
        busy: _busy,
        isLoading: pageStates.first.isLoading,
        isLoadingMore: isLoadingMore,
        error: pageStates.first.hasError ? pageStates.first.error : null,
        streamError: stream.hasError ? stream.error : null,
        moreError: moreError,
        nextCursor: nextCursor,
        onSetFilter: _setFilter,
        actionFor: (item) => _action(item, voice),
        roomStatusFor: (item) => _roomStatus(item, voice),
        relationshipBusyIds: _relationshipBusy,
        onFollowBack: (item) => unawaited(_setFollowing(item, true)),
        onUnfollow: (item) => unawaited(_setFollowing(item, false)),
        onToggleLiveAlerts: (item, previous) =>
            unawaited(_toggleLiveAlerts(item, previous)),
        onOpen: (item) => unawaited(_openItem(item)),
        viewerId: viewerId,
        onMessage: (item) => unawaited(_messageSender(item)),
        messageBusy: _openingChat,
        onOpenProfile: (item) {
          final actorId = item.actorId;
          if (actorId != null && _canOpenProfile(item)) {
            context.push('/people/${Uri.encodeComponent(actorId)}');
          }
        },
        onMarkRead: (item) =>
            unawaited(_change((actions) => actions.read(item.id))),
        onMarkAllRead: items.isEmpty
            ? null
            : () {
                final front = items.first.id;
                unawaited(_change((actions) => actions.readThrough(front)));
              },
        onRemove: (item) => unawaited(_remove(item)),
        revealedAlert: _revealedAlert,
        onSwipeChanged: (id, side) {
          if (side != null) {
            final next = (id: id, side: side);
            if (!_busy && _revealedAlert != next) {
              setState(() => _revealedAlert = next);
            }
          } else if (_revealedAlert?.id == id) {
            setState(() => _revealedAlert = null);
          }
        },
        onClearHistory: () => unawaited(_clearHistory()),
        onOpenSettings: () => context.push('/settings/notifications'),
        onRetry: _retry,
        onRefresh: _refresh,
        onRetryStream: () => ref.invalidate(inboxEventsProvider),
        onLoadMore: () {
          if (loadMoreCursor != null) _loadMore(loadMoreCursor);
        },
        onEmptyAction: _openEmptyAction,
      ),
    );
  }
}
