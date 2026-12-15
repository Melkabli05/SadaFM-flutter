import 'live_inbox.dart';

enum AlertRoomStatus { unknown, live, ended, unavailable }

enum AlertAction { none, join, joining, returnToRoom, discussion, profile }

bool isRoomAlert(InboxItem item) => switch (item.type) {
  'HOST_WENT_LIVE' ||
  'ROOM_DIRECT_INVITE' ||
  'COMMENT_MENTION' ||
  'COMMENT_REPLY' => item.referenceId?.isNotEmpty == true,
  _ => false,
};

AlertAction alertAction(
  InboxItem item, {
  required AlertRoomStatus room,
  bool current = false,
  bool joining = false,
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
  if (room != AlertRoomStatus.live && !current) return AlertAction.none;
  return switch (item.type) {
    'COMMENT_MENTION' || 'COMMENT_REPLY' => AlertAction.discussion,
    _ => current ? AlertAction.returnToRoom : AlertAction.join,
  };
}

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
