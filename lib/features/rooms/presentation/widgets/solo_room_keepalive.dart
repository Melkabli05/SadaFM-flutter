import 'package:material_ui/material_ui.dart';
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
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.timer_outlined),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(context.l.soloRoomIdleWarning),
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: voice.fresh && voice.connected && !voice.busy
                    ? () async {
                        final keptAlive = await voice.keepSoloRoomAlive(myId);
                        if (keptAlive && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.l.roomKeptLive)),
                          );
                        }
                      }
                    : null,
                child: Text(context.l.stayLive),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
