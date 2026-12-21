import 'package:material_ui/material_ui.dart' show BuildContext;
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';

import 'live_inbox.dart';

enum AlertRoomStatus { unknown, live, ended, unavailable }

enum AlertAction {
  none,
  checkRoom,
  checkingRoom,
  join,
  joining,
  returnToRoom,
  discussion,
  profile,
}

Future<AlertRoomStatus> checkInviteRoom(RoomApi api, String id) async {
  try {
    final response = await api.room(id, includeSpeakers: false);
    final data = response.data;
    return switch (data) {
      {'id': String roomId, 'status': 'ACTIVE'} when roomId == id =>
        AlertRoomStatus.live,
      {'id': String roomId, 'status': 'CLOSED'} when roomId == id =>
        AlertRoomStatus.ended,
      _ => throw const FormatException('Invalid room status'),
    };
  } on ApiFailure catch (error) {
    // Do not reveal whether a missing or inaccessible room ever existed.
    if ([403, 404, 410].contains(error.status)) {
      return AlertRoomStatus.unavailable;
    }
    rethrow;
  }
}

bool isRoomAlert(InboxItem item) => switch (item.type) {
  'HOST_WENT_LIVE' ||
  'ROOM_DIRECT_INVITE' ||
  'COMMENT_MENTION' ||
  'COMMENT_REPLY' => item.referenceId?.isNotEmpty == true,
  _ => false,
};

bool canMessageAlert(InboxItem item, String? viewerId) {
  final actor = item.actorId?.trim();
  return viewerId != null &&
      viewerId.isNotEmpty &&
      actor != null &&
      actor.isNotEmpty &&
      actor != viewerId &&
      (item.type == 'NEW_FOLLOWER' || item.type == 'ROOM_DIRECT_INVITE');
}

AlertAction alertAction(
  InboxItem item, {
  required AlertRoomStatus room,
  bool current = false,
  bool joining = false,
  bool checking = false,
}) {
  if (item.type == 'NEW_FOLLOWER' && item.actorId?.isNotEmpty == true) {
    return AlertAction.profile;
  }
  if (!isRoomAlert(item) ||
      room == AlertRoomStatus.ended ||
      room == AlertRoomStatus.unavailable) {
    return AlertAction.none;
  }
  if (joining) return AlertAction.joining;
  if (room != AlertRoomStatus.live && !current) {
    if (item.type != 'ROOM_DIRECT_INVITE' ||
        item.referenceId?.trim().isNotEmpty != true) {
      return AlertAction.none;
    }
    return checking ? AlertAction.checkingRoom : AlertAction.checkRoom;
  }
  return switch (item.type) {
    'COMMENT_MENTION' || 'COMMENT_REPLY' => AlertAction.discussion,
    _ => current ? AlertAction.returnToRoom : AlertAction.join,
  };
}

String alertFilterLabel(BuildContext context, NotificationFilter filter) =>
    switch (filter) {
      NotificationFilter.all => context.l.all,
      NotificationFilter.unread => context.l.unread,
      NotificationFilter.live => context.l.rooms,
      NotificationFilter.social => context.l.social,
    };

bool matchesAlertFilter(InboxItem item, NotificationFilter filter) =>
    switch (filter) {
      NotificationFilter.all => true,
      NotificationFilter.unread => !item.read,
      NotificationFilter.live =>
        item.type == 'HOST_WENT_LIVE' || item.type == 'ROOM_DIRECT_INVITE',
      NotificationFilter.social =>
        item.type == 'NEW_FOLLOWER' ||
            item.type == 'COMMENT_MENTION' ||
            item.type == 'COMMENT_REPLY',
    };

enum AlertDay { today, yesterday, earlier }

AlertDay alertDay(InboxItem item, DateTime now) {
  final created = DateTime.tryParse(item.createdAt)?.toLocal();
  if (created == null) return AlertDay.earlier;
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  if (!created.isBefore(today)) return AlertDay.today;
  return created.isBefore(yesterday) ? AlertDay.earlier : AlertDay.yesterday;
}

/// Consecutive related notices form a visual digest, without mutating read state.
List<List<InboxItem>> groupAlerts(Iterable<InboxItem> items) {
  final groups = <List<InboxItem>>[];
  for (final item in items) {
    if (groups.isNotEmpty && _related(groups.last.first, item)) {
      groups.last.add(item);
    } else {
      groups.add([item]);
    }
  }
  return groups;
}

bool _related(InboxItem first, InboxItem next) {
  if (first.type == 'NEW_FOLLOWER') {
    return next.type == first.type && !first.read && !next.read;
  }
  if (first.actorId == null || first.actorId != next.actorId) return false;
  final from = DateTime.tryParse(first.createdAt);
  final to = DateTime.tryParse(next.createdAt);
  if (from == null || to == null) return false;
  final delta = from.difference(to).abs();
  if (first.type == 'HOST_WENT_LIVE') {
    return next.type == first.type && delta <= const Duration(hours: 12);
  }
  bool comment(InboxItem item) =>
      item.type == 'COMMENT_MENTION' || item.type == 'COMMENT_REPLY';
  return comment(first) &&
      comment(next) &&
      first.referenceId?.isNotEmpty == true &&
      first.referenceId == next.referenceId &&
      delta <= const Duration(hours: 6);
}
