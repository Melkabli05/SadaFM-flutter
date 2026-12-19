import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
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
        shape: SadaShapes.expressiveSurface,
        child: InkWell(
          customBorder: SadaShapes.expressiveSurface,
          onTap: () => context.push('/room/${room.id}'),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: ShapeDecoration(
                    color: colors.surfaceContainerLowest,
                    shape: const CircleBorder(),
                  ),
                  child: Icon(Icons.graphic_eq, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        room.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        action,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.onPrimaryContainer),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  style: context.tonalActionStyle,
                  tooltip: action,
                  onPressed: session.onStage
                      ? controller.toggleMic
                      : controller.raiseHand,
                  icon: AnimatedSwitcher(
                    duration: SadaMotion.duration(context, SadaMotion.fast),
                    switchInCurve: SadaMotion.effectsCurve,
                    switchOutCurve: SadaMotion.effectsCurve,
                    child: Icon(
                      !session.onStage
                          ? Icons.pan_tool_outlined
                          : session.muted
                          ? Icons.mic_off
                          : Icons.mic,
                      key: ValueKey((session.onStage, session.muted)),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l.leave,
                  onPressed: controller.leave,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
