import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/alert_presentation.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/live_alerts_view.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/join_demo_room.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  NotificationFilter _filter = NotificationFilter.all;
  AlertSwipe? _revealedAlert;
  final _openedAt = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(alertsProvider);
    final visible = ref.watch(visibleAlertsProvider);
    final activeRoom = ref.watch(roomSessionProvider).room?.id;
    final fixtures = [
      (
        2,
        'ROOM_DIRECT_INVITE',
        'Chadia',
        'chadia',
        'english',
        'English practice',
        4,
      ),
      (
        0,
        'HOST_WENT_LIVE',
        'Jilali 2',
        null,
        'demo-ended',
        'Spanish practice',
        16,
      ),
      (1, 'NEW_FOLLOWER', 'Lina', 'lina', null, null, 40),
      (
        3,
        'COMMENT_MENTION',
        'Nora',
        'nora',
        'french',
        'Come practise with us.',
        90,
      ),
      (
        4,
        'COMMENT_REPLY',
        'Imane',
        'imane',
        'small-stage',
        'Let’s try that pronunciation again.',
        120,
      ),
    ];
    final items = [
      for (final (id, type, name, actor, room, body, minutes) in fixtures)
        if (visible.contains(id))
          InboxItem.fromJson({
            'id': '$id',
            'type': type,
            'actorName': name,
            'actorId': actor,
            'actorAvatar': demoAvatarFor(name),
            'referenceId': room,
            'body': body,
            'createdAt': _openedAt
                .subtract(Duration(minutes: minutes))
                .toIso8601String(),
            'read': !unread.contains(id),
          }),
    ];

    AlertRoomStatus roomStatus(InboxItem item) {
      if (item.referenceId == 'demo-ended') return AlertRoomStatus.ended;
      return demoRooms.any((room) => room.id == item.referenceId)
          ? AlertRoomStatus.live
          : AlertRoomStatus.unknown;
    }

    void markRead(InboxItem item) =>
        ref.read(alertsProvider.notifier).read(int.parse(item.id));
    void openProfile(InboxItem item) {
      if (item.actorId case final id?) {
        context.push('/people/${Uri.encodeComponent(id)}');
      }
    }

    return LiveAlertsView(
      preview: true,
      items: items,
      imageOrigin: Uri(),
      filter: _filter,
      unreadCount: unread.length,
      busy: false,
      isLoading: false,
      isLoadingMore: false,
      error: null,
      streamError: null,
      moreError: null,
      nextCursor: null,
      onSetFilter: (value) => setState(() {
        _filter = value;
        _revealedAlert = null;
      }),
      actionFor: (item) => alertAction(
        item,
        room: roomStatus(item),
        current: activeRoom != null && activeRoom == item.referenceId,
      ),
      roomStatusFor: roomStatus,
      relationshipBusyIds: const {},
      onFollowBack: (_) {},
      onUnfollow: (_) {},
      onToggleLiveAlerts: (_, _) {},
      onOpenProfile: openProfile,
      onOpen: (item) {
        if (item.type == 'NEW_FOLLOWER') {
          markRead(item);
          openProfile(item);
          return;
        }
        final room = demoRooms
            .where((room) => room.id == item.referenceId)
            .firstOrNull;
        if (room == null) return;
        markRead(item);
        if (activeRoom == room.id) {
          context.push('/room/${Uri.encodeComponent(room.id)}');
        } else {
          joinDemoRoom(context, ref, room);
        }
      },
      onMarkRead: markRead,
      onMarkAllRead: unread.isEmpty
          ? null
          : ref.read(alertsProvider.notifier).readAll,
      onRemove: (item) async {
        if (await confirmAction(
              context,
              context.l.removeAlertConfirm,
              action: context.l.remove,
              isDestructive: true,
            ) &&
            mounted) {
          ref.read(visibleAlertsProvider.notifier).remove(int.parse(item.id));
          setState(() => _revealedAlert = null);
        }
      },
      onClearHistory: () async {
        final filter = _filter;
        if (await confirmAction(
              context,
              filter == NotificationFilter.all
                  ? context.l.clearConfirm
                  : context.l.alertClearCategory(
                      alertFilterLabel(context, filter),
                    ),
              action: context.l.remove,
              isDestructive: true,
            ) &&
            mounted) {
          final controller = ref.read(visibleAlertsProvider.notifier);
          for (final item in items.where(
            (item) => matchesAlertFilter(item, filter),
          )) {
            controller.remove(int.parse(item.id));
          }
          setState(() => _revealedAlert = null);
        }
      },
      onOpenSettings: () => context.push('/settings/notifications'),
      onRetry: () {},
      onRetryStream: () {},
      onLoadMore: () {},
      onEmptyAction: () {
        if (_filter == NotificationFilter.unread) {
          setState(() => _filter = NotificationFilter.all);
        } else {
          context.go(_filter == NotificationFilter.live ? '/rooms' : '/people');
        }
      },
      revealedAlert: _revealedAlert,
      onSwipeChanged: (id, side) {
        if (side != null || _revealedAlert?.id == id) {
          setState(
            () => _revealedAlert = side == null ? null : (id: id, side: side),
          );
        }
      },
    );
  }
}
