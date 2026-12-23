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
    void openRoom() => context.push('/room/${room.id}');
    final l = context.l;
    final (label, tooltip, icon, VoidCallback? action) = switch (session) {
      _ when session.onStage => (
        session.muted ? l.micOff : l.micOn,
        session.muted ? l.unmute : l.mute,
        session.muted ? Icons.mic_off : Icons.mic,
        controller.toggleMic,
      ),
      _ when session.hasMicroMicInvitation => (
        l.microMicInviteTitle,
        l.roomReturnNamed(room.title),
        Icons.mic_external_on,
        openRoom,
      ),
      _ when session.invited => (
        l.roomStageInviteTitle,
        l.roomReturnNamed(room.title),
        Icons.arrow_circle_up_outlined,
        openRoom,
      ),
      _ when room.canManage => (
        session.hasSeat ? l.joinStage : l.stageAtCapacity,
        session.hasSeat ? l.joinStage : l.stageAtCapacity,
        Icons.arrow_circle_up_outlined,
        session.canJoinStage ? controller.joinStage : null,
      ),
      _ => (
        session.handRaised ? l.cancelHand : l.raiseHand,
        session.handRaised ? l.cancelHand : l.raiseHand,
        Icons.pan_tool_outlined,
        session.canRaiseHand ? controller.raiseHand : null,
      ),
    };
    return RoomReturnBar(
      key: const ValueKey('preview-room-return-bar'),
      includeBottomInset: includeBottomInset,
      compact: compact,
      title: room.title,
      icon: Icons.graphic_eq,
      isSomeoneSpeaking: () => session.activePreviewSpeaker != null,
      onReturn: openRoom,
      status: Text(
        '${context.l.demoPreview} · $label',
        style: context.text.labelMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
      actions: [
        RoomReturnAction(
          tooltip: tooltip,
          active: session.onStage
              ? !session.muted
              : session.hasMicroMicInvitation ||
                    session.invited ||
                    room.canManage
              ? null
              : session.handRaised,
          onPressed: action,
          icon: icon,
        ),
        RoomReturnAction(
          buttonKey: const ValueKey('mini-room-leave'),
          tooltip: context.l.roomLeave,
          icon: Icons.call_end_outlined,
          destructive: true,
          onPressed: () async {
            final confirmed = await confirmAction(
              context,
              session.draft.trim().isEmpty
                  ? l.leaveConfirm
                  : l.roomDiscardDraftPrompt,
              action: session.draft.trim().isEmpty
                  ? l.leave
                  : l.roomDiscardAndLeave,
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
