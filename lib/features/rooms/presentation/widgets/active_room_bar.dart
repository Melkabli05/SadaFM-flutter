import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_return_bar.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

class ActiveRoomBar extends ConsumerWidget {
  const ActiveRoomBar({
    this.includeBottomInset = true,
    this.compact = false,
    super.key,
  });
  final bool includeBottomInset, compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(roomSessionProvider);
    final room = session.room;
    if (room == null) return const SizedBox.shrink();
    final controller = ref.read(roomSessionProvider.notifier);
    final action = session.onStage
        ? (session.muted ? context.l.micOff : context.l.micOn)
        : (session.handRaised ? context.l.cancelHand : context.l.raiseHand);
    return RoomReturnBar(
      key: const ValueKey('preview-room-return-bar'),
      includeBottomInset: includeBottomInset,
      compact: compact,
      title: room.title,
      icon: Icons.graphic_eq,
      isSomeoneSpeaking: () => session.speakers.contains(room.previewSpeaker),
      onReturn: () => context.push('/room/${room.id}'),
      status: Text(
        '${context.l.demoPreview} · $action',
        style: context.text.labelMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
      actions: [
        RoomReturnAction(
          tooltip: session.onStage
              ? (session.muted ? context.l.unmute : context.l.mute)
              : action,
          active: session.onStage && !session.muted,
          onPressed: session.onStage
              ? controller.toggleMic
              : controller.raiseHand,
          icon: !session.onStage
              ? Icons.pan_tool_outlined
              : session.muted
              ? Icons.mic_off
              : Icons.mic,
        ),
        RoomReturnAction(
          buttonKey: const ValueKey('mini-room-leave'),
          tooltip: context.l.roomLeave,
          icon: Icons.call_end_outlined,
          onPressed: () async {
            final confirmed = await confirmAction(
              context,
              context.l.leaveConfirm,
              action: context.l.leave,
              isDestructive: true,
            );
            if (confirmed &&
                context.mounted &&
                ref.read(roomSessionProvider).room?.id == room.id) {
              controller.leave();
            }
          },
        ),
      ],
    );
  }
}
