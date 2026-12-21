import 'dart:async';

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
    return _InviteCard(key: ValueKey(invite.id), voice: voice, invite: invite);
  }
}

class _InviteCard extends StatefulWidget {
  const _InviteCard({required this.voice, required this.invite, super.key});

  final LiveVoice voice;
  final MicroMicInvite invite;

  @override
  State<_InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends State<_InviteCard> {
  Timer? _countdown;

  int get _seconds =>
      (widget.invite.expiresAt.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil()
          .clamp(0, 3600);

  @override
  void initState() {
    super.initState();
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds == 0) timer.cancel();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final voice = widget.voice;
    final invite = widget.invite;
    final enabled =
        voice.connected && voice.fresh && !voice.busy && _seconds > 0;
    final tone = SadaAccent.coral.colors(context.colors);
    return Material(
      color: tone.container,
      borderRadius: BorderRadius.circular(SadaRadii.surface),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                context.l.microMicInviteTitle,
                style: context.text.titleSmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ),
            Text(
              context.l.microMicInviteExpiresIn(_seconds),
              style: context.text.labelMedium?.copyWith(
                color: tone.onContainer,
              ),
            ),
            if (invite.note case final note?) ...[
              const SizedBox(height: Space.xs),
              Text(
                note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ],
            const SizedBox(height: Space.xs),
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
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: context.colors.primary,
                    foregroundColor: context.colors.onPrimary,
                  ).copyWith(shape: SadaShapes.press(context)),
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
