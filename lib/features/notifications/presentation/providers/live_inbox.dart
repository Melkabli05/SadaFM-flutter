import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';

class InboxItem {
  InboxItem.fromJson(Map<String, dynamic> data)
    : id = data['id'] as String,
      createdAt = data['createdAt'] as String,
      title = data['title'] as String?,
      body = data['body'] as String?,
      actor = data['actorName'] as String?,
      actorId = data['actorId'] as String?,
      actorAvatarUrl = data['actorAvatar'] as String?,
      referenceId = data['referenceId'] as String?,
      type = data['type'] as String,
      read = data['read'] as bool;
  final String id, createdAt, type;
  final String? title, body, actor, actorId, actorAvatarUrl, referenceId;
  String? get destination {
    final (base, target) = switch (type) {
      'NEW_FOLLOWER' => ('people', actorId),
      'HOST_WENT_LIVE' ||
      'ROOM_DIRECT_INVITE' ||
      'COMMENT_MENTION' ||
      'COMMENT_REPLY' => ('room', referenceId),
      _ => ('', null),
    };
    if (target == null || target.isEmpty) return null;
    return '/$base/${Uri.encodeComponent(target)}';
  }

  final bool read;
}

typedef InboxCursor = ({String time, String id});

class InboxPage {
  const InboxPage(this.items, this.next);

  final List<InboxItem> items;
  final InboxCursor? next;
}

final inboxPageProvider = FutureProvider.autoDispose
    .family<InboxPage, InboxCursor?>((ref, cursor) async {
      final api = NotificationsApi(ref.watch(userClientProvider));
      final result =
          (await api.notifications(
                afterCreatedAt: cursor?.time,
                afterId: cursor?.id,
              )).data
              as Map<String, dynamic>;
      final items = (result['content'] as List)
          .cast<Map<String, dynamic>>()
          .map(InboxItem.fromJson)
          .toList();
      final next = result['hasNext'] == true
          ? (
              time: result['nextAfterCreatedAt'] as String,
              id: result['nextAfterId'] as String,
            )
          : null;
      return InboxPage(items, next);
    }, retry: (_, _) => null);

/// Bounded, read-only view of follower notices already represented in Alerts.
final unreadFollowerIdsProvider = Provider.autoDispose<Set<String>>((ref) {
  final page = ref.watch(inboxPageProvider(null)).asData?.value;
  return {
    for (final item in page?.items ?? const <InboxItem>[])
      if (!item.read && item.type == 'NEW_FOLLOWER')
        if (item.actorId case final id? when id.isNotEmpty) id,
  };
});

final unreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final result = await NotificationsApi(ref.watch(userClientProvider))
      .unreadCount();
  return (result.data as Map<String, dynamic>)['count'] as int;
}, retry: (_, _) => null);

final liveInboxActionsProvider = Provider((ref) {
  return LiveInboxActions(NotificationsApi(ref.watch(userClientProvider)));
});

class LiveInboxActions {
  const LiveInboxActions(this._api);

  final NotificationsApi _api;

  Future<void> read(String notificationId) async {
    await _api.read(notificationId);
  }

  Future<void> readThrough(String id) async {
    await _api.readThrough(id);
  }

  Future<void> remove(String notificationId) async {
    await _api.removeNotification(notificationId);
  }

  Future<void> clearAll([
    NotificationFilter filter = NotificationFilter.all,
  ]) async {
    await _api.clearNotifications(filter);
  }
}

typedef InboxSignal = ({
  String? actorId,
  bool? following,
  bool? followsMe,
  bool refresh,
  ServerEvent? dmEvent,
  Object? refreshToken,
});

InboxSignal? inboxSignalFor(ServerEvent event) {
  if (event.name == 'connected') {
    return (
      actorId: null,
      following: null,
      followsMe: null,
      refresh: true,
      dmEvent: null,
      // Equal Riverpod values are suppressed; every delivery can need a fetch.
      refreshToken: Object(),
    );
  }
  if (event.name.startsWith('DM_')) {
    try {
      final data = jsonDecode(event.data);
      if (data is Map<String, dynamic> &&
          data['conversationId'] is String &&
          data['type'] == event.name) {
        return (
          actorId: null,
          following: null,
          followsMe: null,
          refresh: false,
          dmEvent: event,
          refreshToken: null,
        );
      }
    } on FormatException {
      // Ignore malformed transient events.
    }
    return null;
  }
  if (event.name == 'notification' && event.id != null) {
    return (
      actorId: null,
      following: null,
      followsMe: null,
      refresh: false,
      dmEvent: null,
      refreshToken: Object(),
    );
  }
  if (event.name != 'relationship') return null;
  try {
    final data = jsonDecode(event.data);
    if (data is Map<String, dynamic> &&
        data['userId'] is String &&
        data['following'] is bool &&
        data['followsMe'] is bool) {
      return (
        actorId: data['userId'] as String,
        following: data['following'] as bool,
        followsMe: data['followsMe'] as bool,
        refresh: false,
        dmEvent: null,
        refreshToken: null,
      );
    }
  } on FormatException {
    // A malformed event must not interrupt notifications.
  }
  return null;
}

final inboxEventsProvider = StreamProvider.autoDispose<InboxSignal>((
  ref,
) async* {
  final api = ref.watch(userClientProvider);
  final transport = http.Client();
  var closed = false;
  ref.onDispose(() {
    closed = true;
    transport.close();
  });
  String? lastId;
  var failures = 0;
  while (!closed) {
    try {
      await for (final event in openEvents(
        api,
        transport,
        ['notifications', 'stream'],
        lastId: lastId,
        emitConnected: true,
      )) {
        final signal = inboxSignalFor(event);
        if (signal == null) continue;
        if (event.name != 'connected') failures = 0;
        if (event.name == 'notification') lastId = event.id;
        yield signal;
      }
      if (!closed) throw http.ClientException('Notification stream ended');
    } catch (e) {
      if (closed) return;
      if (e is ApiFailure && (e.status == 401 || e.status == 403)) rethrow;
      if (++failures > 4) rethrow;
      await Future<void>.delayed(Duration(seconds: 1 << failures));
    }
  }
}, retry: (_, _) => null);

// Resolved on demand when a live-alert menu is opened, not for every inbox row.
final alertLiveMuteProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, id) =>
      ref.watch(memberRelationshipActionsProvider).liveNotificationsMuted(id),
  retry: (_, _) => null,
);
