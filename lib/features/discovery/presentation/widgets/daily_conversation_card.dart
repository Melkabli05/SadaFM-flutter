import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class DailyConversationCard extends StatelessWidget {
  const DailyConversationCard({
    required this.prompt,
    required this.canStartRoom,
    required this.onStartRoom,
    super.key,
  });

  final DailyConversationPrompt prompt;
  final bool canStartRoom;
  final VoidCallback onStartRoom;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.extraExtraLarge,
    child: Padding(
      padding: const EdgeInsets.all(Space.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.todayConversationForLanguage(
                    languageLabel(context, prompt.practiceLanguage),
                  ),
                  style: context.text.titleMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: Space.sm),
                Text(
                  prompt.topic,
                  textDirection: prompt.topicLanguage == 'ar'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: context.text.headlineSmall,
                ),
                const SizedBox(height: Space.xs),
                Text(
                  context.l.topicInLanguage(
                    languageLabel(context, prompt.topicLanguage),
                  ),
                  style: context.text.bodyLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                if (canStartRoom) ...[
                  const SizedBox(height: Space.md),
                  FilledButton(
                    onPressed: onStartRoom,
                    child: Text(context.l.startARoom),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          ExcludeSemantics(
            child: Material(
              color: context.colors.tertiaryContainer,
              shape: SadaShapes.expressiveSurface,
              child: SizedBox.square(
                dimension: 64,
                child: Icon(
                  _iconFor(prompt.category),
                  color: context.colors.onTertiaryContainer,
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  IconData _iconFor(String category) => switch (category) {
    'travel' => Icons.flight,
    'education' => Icons.school_outlined,
    'food' => Icons.restaurant,
    'music' => Icons.music_note,
    'entertainment' => Icons.movie_outlined,
    'hobbies' => Icons.interests,
    'culture' => Icons.public,
    'technology' => Icons.laptop,
    'career' => Icons.work_outline,
    'friendship' => Icons.group_outlined,
    _ => Icons.coffee_outlined,
  };
}
