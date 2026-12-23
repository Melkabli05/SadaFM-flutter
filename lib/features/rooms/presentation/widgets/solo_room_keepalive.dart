import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/primary_action.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class SoloRoomKeepalive extends StatelessWidget {
  const SoloRoomKeepalive({
    required this.voice,
    required this.room,
    required this.myId,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String myId;

  @override
  Widget build(BuildContext context) {
    if (room.role != 'HOST' ||
        room.room.count > 1 ||
        voice.soloRoomIdleWarningTargetUserId != myId) {
      return const SizedBox.shrink();
    }
    final tone = SadaAccent.amber.colors(context.colors);
    final action = SadaPrimaryAction(
      compact: true,
      label: context.l.stayLive,
      onPressed: voice.fresh && voice.connected && !voice.busy
          ? () async {
              final keptAlive = await voice.keepSoloRoomAlive(myId);
              if (keptAlive && context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(context.l.roomKeptLive)));
              }
            }
          : null,
    );
    final notice = Row(
      children: [
        Icon(Icons.timer_outlined, color: tone.onContainer),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              context.l.soloRoomIdleWarning,
              style: context.text.bodySmall?.copyWith(color: tone.onContainer),
            ),
          ),
        ),
      ],
    );
    return Card.filled(
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final stack =
                bounds.maxWidth < 360 || SadaLayout.stacksForLargeText(context);
            return stack
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Space.xs,
                    children: [
                      notice,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: action,
                      ),
                    ],
                  )
                : Row(
                    spacing: Space.sm,
                    children: [
                      Expanded(child: notice),
                      action,
                    ],
                  );
          },
        ),
      ),
    );
  }
}
