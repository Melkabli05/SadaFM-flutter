import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

/// Direct room-level reactions keep the same labeled 48dp target in all docks.
class RoomReactionShortcut extends StatelessWidget {
  const RoomReactionShortcut({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('room-reaction-shortcut'),
    tooltip: context.l.reactToRoom,
    onPressed: onPressed,
    icon: const Icon(Icons.sentiment_satisfied_alt_outlined, size: 18),
    constraints: const BoxConstraints.tightFor(
      width: Space.xxxxl,
      height: Space.xxxxl,
    ),
  );
}

class RoomReactions extends StatelessWidget {
  const RoomReactions(
    this.voice, {
    this.showBursts = true,
    this.tonal = true,
    super.key,
  });
  final LiveVoice voice;
  final bool showBursts;
  final bool tonal;

  static const reactions = [
    ('THUMBS_UP', '👍'),
    ('HEART', '❤️'),
    ('LAUGH', '😂'),
    ('CLAP', '👏'),
    ('FIRE', '🔥'),
    ('PARTY', '🎉'),
    ('SMILE', '😊'),
    ('SPARKLES', '✨'),
    ('WOW', '😮'),
    ('THANKS', '🙏'),
  ];

  static String label(BuildContext context, String reaction) =>
      switch (reaction) {
        'THUMBS_UP' => context.l.reactionThumbsUp,
        'HEART' => context.l.reactionHeart,
        'LAUGH' => context.l.reactionLaugh,
        'CLAP' => context.l.reactionClap,
        'FIRE' => context.l.reactionFire,
        'PARTY' => context.l.reactionParty,
        'SMILE' => context.l.reactionSmile,
        'SPARKLES' => context.l.reactionSparkles,
        'WOW' => context.l.reactionWow,
        'THANKS' => context.l.reactionThanks,
        _ => context.l.reaction,
      };

  Future<void> openPicker(BuildContext context) async {
    final reaction = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                sheetContext.l.reactToRoom,
                style: sheetContext.text.titleLarge,
              ),
            ),
            const SizedBox(height: Space.md),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 5,
              children: [
                for (final (code, emoji) in reactions)
                  IconButton(
                    tooltip: label(sheetContext, code),
                    onPressed: () => Navigator.pop(sheetContext, code),
                    icon: Text(emoji, style: const TextStyle(fontSize: 28)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    if (reaction != null && context.mounted) {
      await voice.sendReaction(reaction);
    }
  }

  @override
  Widget build(BuildContext context) {
    final VoidCallback? react = voice.connected && voice.fresh && !voice.busy
        ? () => openPicker(context)
        : null;
    final trigger = tonal
        ? IconButton.filledTonal(
            style: context.tonalActionStyle,
            tooltip: context.l.reaction,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            onPressed: react,
            icon: const Icon(Icons.add_reaction_outlined),
          )
        : RoomReactionShortcut(onPressed: react);
    if (!showBursts || voice.reactionBursts.isEmpty) return trigger;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [RoomReactionBursts(voice), trigger],
    );
  }
}

class RoomReactionBursts extends StatelessWidget {
  const RoomReactionBursts(this.voice, {super.key});
  final LiveVoice voice;

  @override
  Widget build(BuildContext context) {
    if (voice.reactionBursts.isEmpty) return const SizedBox.shrink();
    return AnimatedSize(
      duration: SadaMotion.duration(context, SadaMotion.standard),
      curve: SadaMotion.spatialCurve,
      child: Wrap(
        spacing: Space.sm,
        runSpacing: Space.xs,
        children: [
          for (final burst in voice.reactionBursts)
            Semantics(
              label: RoomReactions.label(context, burst.reaction),
              child: Text(
                burst.emoji,
                key: ValueKey(burst.id),
                style: context.text.headlineSmall,
              ),
            ),
        ],
      ),
    );
  }
}
