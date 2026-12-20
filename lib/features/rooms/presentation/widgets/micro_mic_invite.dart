import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class MicroMicInvitePrompt extends StatelessWidget {
  const MicroMicInvitePrompt({required this.voice, super.key});

  final LiveVoice voice;

  @override
  Widget build(BuildContext context) {
    final invite = voice.microMicInvite;
    if (invite == null) return const SizedBox.shrink();
    final enabled = voice.connected && voice.fresh && !voice.busy;

    return Material(
      color: context.colors.secondaryContainer,
      borderRadius: BorderRadius.circular(SadaRadii.surface),
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                context.l.microMicInviteTitle,
                style: context.text.titleMedium,
              ),
            ),
            if (invite.note case final note?) ...[
              const SizedBox(height: Space.xs),
              Text(note),
            ],
            const SizedBox(height: Space.md),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: enabled
                      ? () => voice.respondToMicroMicInvite(false)
                      : null,
                  child: Text(context.l.passMicroMicInvite),
                ),
                FilledButton.tonal(
                  style: context.tonalActionStyle,
                  onPressed: enabled
                      ? () => voice.respondToMicroMicInvite(true)
                      : null,
                  child: Text(context.l.acceptMicroMicInvite),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
