import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

class ActiveRoomBar extends ConsumerWidget {
  const ActiveRoomBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(roomSessionProvider);
    final room = session.room;
    if (room == null) return const SizedBox.shrink();
    final controller = ref.read(roomSessionProvider.notifier);
    final action = session.onStage
        ? (session.muted ? context.l.micOff : context.l.micOn)
        : (session.handRaised ? context.l.cancelHand : context.l.raiseHand);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
      child: Material(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 4),
          leading: Icon(Icons.graphic_eq, color: colors.onPrimaryContainer),
          title: Text(
            room.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            action,
            style: TextStyle(color: colors.onPrimaryContainer),
          ),
          onTap: () => context.push('/room/${room.id}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: action,
                onPressed: session.onStage
                    ? controller.toggleMic
                    : controller.raiseHand,
                icon: Icon(
                  !session.onStage
                      ? Icons.pan_tool_outlined
                      : session.muted
                      ? Icons.mic_off
                      : Icons.mic,
                ),
              ),
              IconButton(
                tooltip: context.l.leave,
                onPressed: () async {
                  if (await confirmAction(
                        context,
                        context.l.leaveConfirm,
                        action: context.l.leave,
                      ) &&
                      context.mounted &&
                      ref.read(roomSessionProvider).room?.id == room.id) {
                    controller.leave();
                  }
                },
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
