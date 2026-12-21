import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

bool isAudibleRoomSpeaker(LiveVoice voice, JoinedRoom room, String id) =>
    voice.connected &&
    !voice.reconnecting &&
    !room.hostMuted(id) &&
    voice.participantIsMuted(id) != true &&
    voice.participantIsSpeaking(id) == true;

/// The same audio-driven overlay on the stage and minimized player. Its
/// outline never moves the avatar or keeps an idle animation running.
class RoomSpeakingCue extends StatelessWidget {
  const RoomSpeakingCue({
    required this.speaking,
    required this.child,
    super.key,
  });

  final bool speaking;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final accent = SadaAccent.positive.colors(context.colors);
    return AnimatedContainer(
      duration: SadaMotion.duration(
        context,
        speaking ? SadaMotion.fast : SadaMotion.standard,
      ),
      curve: SadaMotion.effectsCurve,
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: accent.ink.withValues(alpha: speaking ? 1 : 0),
          width: Space.xxs,
        ),
      ),
      child: Padding(padding: const EdgeInsets.all(Space.xxs), child: child),
    );
  }
}
