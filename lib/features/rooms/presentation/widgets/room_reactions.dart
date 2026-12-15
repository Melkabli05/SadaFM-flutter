import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class RoomReactions extends StatelessWidget {
  const RoomReactions(this.voice, {super.key});
  final LiveVoice voice;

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

  String label(BuildContext context, String reaction) => switch (reaction) {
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
        padding: const EdgeInsets.all(16),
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
            const SizedBox(height: 12),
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (voice.reactionBursts.isNotEmpty)
        AnimatedSize(
          duration: SadaMotion.duration(
            context,
            const Duration(milliseconds: 180),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final burst in voice.reactionBursts)
                Semantics(
                  label: label(context, burst.reaction),
                  child: Text(
                    burst.emoji,
                    key: ValueKey(burst.id),
                    style: context.text.headlineSmall,
                  ),
                ),
            ],
          ),
        ),
      IconButton.filledTonal(
        tooltip: context.l.reaction,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        onPressed: voice.connected && voice.fresh && !voice.busy
            ? () => openPicker(context)
            : null,
        icon: const Icon(Icons.add_reaction_outlined),
      ),
    ],
  );
}
