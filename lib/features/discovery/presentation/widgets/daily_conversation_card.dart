import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class DailyConversationCard extends StatelessWidget {
  const DailyConversationCard({
    required this.prompt,
    this.recommendedRoom,
    required this.canStartRoom,
    required this.onStartRoom,
    required this.onJoinRecommendedRoom,
    required this.onRotatePrompt,
    super.key,
  });

  final DailyConversationPrompt prompt;
  final ListedRoom? recommendedRoom;
  final bool canStartRoom;
  final VoidCallback onStartRoom;
  final VoidCallback onJoinRecommendedRoom;
  final VoidCallback onRotatePrompt;

  @override
  Widget build(BuildContext context) {
    final recommendedRoom = this.recommendedRoom;
    final eyebrow = recommendedRoom == null
        ? context.l.todayConversationForLanguage(
            languageLabel(context, prompt.practiceLanguage),
          )
        : context.l.forYou;
    final headline = recommendedRoom == null
        ? prompt.topic
        : context.l.practiceLanguageQuestion(
            languageLabel(context, recommendedRoom.language),
          );
    final meta = recommendedRoom?.title;
    final accent = recommendedRoom == null
        ? context.colors.secondaryContainer
        : context.colors.primaryContainer;
    final onAccent = recommendedRoom == null
        ? context.colors.onSecondaryContainer
        : context.colors.onPrimaryContainer;

    return Card(
      margin: EdgeInsets.zero,
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.large,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    eyebrow,
                    style: context.text.labelLarge?.copyWith(
                      color: context.colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (recommendedRoom == null)
                  IconButton(
                    tooltip: context.l.showAnotherTopic,
                    onPressed: onRotatePrompt,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    icon: const Icon(Icons.refresh),
                  ),
              ],
            ),
            const SizedBox(height: Space.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    headline,
                    textDirection:
                        recommendedRoom == null && prompt.topicLanguage == 'ar'
                        ? TextDirection.rtl
                        : null,
                    style: context.text.titleLarge,
                  ),
                ),
                const SizedBox(width: Space.sm),
                ExcludeSemantics(
                  child: Material(
                    color: accent,
                    shape: SadaShapes.medium,
                    child: SizedBox.square(
                      dimension: 48,
                      child: Icon(
                        recommendedRoom == null
                            ? _iconFor(prompt.category)
                            : Icons.forum_outlined,
                        color: onAccent,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.xs),
            if (canStartRoom)
              LayoutBuilder(
                builder: (context, constraints) {
                  final action = FilledButton(
                    onPressed: recommendedRoom == null
                        ? onStartRoom
                        : onJoinRecommendedRoom,
                    child: Text(
                      recommendedRoom == null
                          ? context.l.startARoom
                          : context.l.join,
                    ),
                  );
                  if (recommendedRoom == null) {
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: action,
                    );
                  }
                  final inline =
                      constraints.maxWidth >= 320 &&
                      !SadaLayout.stacksForLargeText(context);
                  final supportingText = Text(
                    meta!,
                    maxLines: inline ? 2 : null,
                    overflow: inline ? TextOverflow.ellipsis : null,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  );
                  if (inline) {
                    return Row(
                      children: [
                        Expanded(child: supportingText),
                        const SizedBox(width: Space.xs),
                        action,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      supportingText,
                      const SizedBox(height: Space.sm),
                      action,
                    ],
                  );
                },
              )
            else if (meta != null)
              Text(
                meta,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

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
