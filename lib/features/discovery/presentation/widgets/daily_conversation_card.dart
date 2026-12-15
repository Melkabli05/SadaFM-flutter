import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class DailyConversationCard extends StatelessWidget {
  const DailyConversationCard({
    required this.prompt,
    required this.onStartRoom,
    required this.onRotatePrompt,
    required this.onDismiss,
    super.key,
  });

  final DailyConversationPrompt prompt;
  final VoidCallback onStartRoom;
  final VoidCallback onRotatePrompt;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.large,
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l.todayConversationForLanguage(
                    languageLabel(context, prompt.practiceLanguage),
                  ),
                  style: context.text.labelLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.l.showAnotherTopic,
                onPressed: onRotatePrompt,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                icon: const Icon(Icons.refresh),
              ),
              IconButton(
                tooltip: context.l.dismiss,
                onPressed: onDismiss,
                constraints: const BoxConstraints.tightFor(
                  width: Space.xxxxl,
                  height: Space.xxxxl,
                ),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  prompt.topic,
                  textDirection: prompt.topicLanguage == 'ar'
                      ? TextDirection.rtl
                      : null,
                  style: context.text.titleLarge,
                ),
              ),
              const SizedBox(width: Space.sm),
              ExcludeSemantics(
                child: Material(
                  color: context.colors.secondaryContainer,
                  shape: SadaShapes.medium,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Icon(
                      _iconFor(prompt.category),
                      color: context.colors.onSecondaryContainer,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          FilledButton(
            onPressed: onStartRoom,
            child: Text(context.l.startARoom),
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
