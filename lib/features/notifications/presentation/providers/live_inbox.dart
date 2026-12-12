import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';

class InboxItem {
  InboxItem.fromJson(Map<String, dynamic> data)
    : id = data['id'] as String,
      createdAt = data['createdAt'] as String,
      title = data['title'] as String?,
      body = data['body'] as String?,
      actor = data['actorName'] as String?,
      actorId = data['actorId'] as String?,
      referenceId = data['referenceId'] as String?,
      type = data['type'] as String,
      read = data['read'] as bool;
  final String id, createdAt, type;
  final String? title, body, actor, actorId, referenceId;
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
final inboxPageProvider = FutureProvider.autoDispose
    .family<List<InboxItem>, InboxCursor?>((ref, cursor) async {
      final api = NotificationsApi(ref.watch(userClientProvider));
      final result =
          (await api.notifications(
                afterCreatedAt: cursor?.time,
                afterId: cursor?.id,
              )).data
              as Map<String, dynamic>;
      return (result['content'] as List)
          .cast<Map<String, dynamic>>()
          .map(InboxItem.fromJson)
          .toList();
    }, retry: (_, _) => null);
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

  Future<void> readAll() async {
    await _api.readAll();
  }

  Future<void> remove(String notificationId) async {
    await _api.removeNotification(notificationId);
  }

  Future<void> clearAll() async {
    await _api.clearNotifications(NotificationFilter.all);
  }
}

final inboxEventsProvider = StreamProvider.autoDispose<String>((ref) async* {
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
      await for (final event in openEvents(api, transport, [
        'notifications',
        'stream',
      ], lastId: lastId)) {
        if (event.name != 'notification' || event.id == null) continue;
        failures = 0;
        lastId = event.id;
        yield lastId!;
      }
      if (!closed) throw http.ClientException('Notification stream ended');
    } catch (e) {
      if (closed) return;
      if (e is ApiFailure && (e.status == 401 || e.status == 403)) rethrow;
      if (++failures > 4) rethrow;
      await Future<void>.delayed(Duration(seconds: 1 << failures));
      if (!closed) yield 'refresh';
    }
  }
}, retry: (_, _) => null);
