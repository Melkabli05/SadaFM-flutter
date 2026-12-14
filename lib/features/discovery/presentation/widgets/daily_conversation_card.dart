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
    super.key,
  });

  final DailyConversationPrompt prompt;
  final ListedRoom? recommendedRoom;
  final bool canStartRoom;
  final VoidCallback onStartRoom;
  final VoidCallback onJoinRecommendedRoom;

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
    final meta = recommendedRoom == null
        ? context.l.topicInLanguage(
            languageLabel(context, prompt.topicLanguage),
          )
        : recommendedRoom.title;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: context.text.titleMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(
          headline,
          textDirection: recommendedRoom == null && prompt.topicLanguage == 'ar'
              ? TextDirection.rtl
              : null,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: Space.xs),
        Text(
          meta,
          style: context.text.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        if (canStartRoom) ...[
          const SizedBox(height: Space.md),
          FilledButton(
            onPressed: recommendedRoom == null
                ? onStartRoom
                : onJoinRecommendedRoom,
            child: Text(
              recommendedRoom == null ? context.l.startARoom : context.l.join,
            ),
          ),
        ],
      ],
    );
    final art = ExcludeSemantics(
      child: Material(
        color: context.colors.tertiaryContainer,
        shape: SadaShapes.expressiveSurface,
        child: SizedBox.square(
          dimension: 64,
          child: Icon(
            recommendedRoom == null
                ? _iconFor(prompt.category)
                : Icons.forum_outlined,
            color: context.colors.onTertiaryContainer,
            size: 28,
          ),
        ),
      ),
    );
    final stackContent = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Card(
      margin: EdgeInsets.zero,
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.extraExtraLarge,
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: LayoutBuilder(
          builder: (context, constraints) =>
              stackContent || constraints.maxWidth < 320
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: art,
                    ),
                    const SizedBox(height: Space.md),
                    copy,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: copy),
                    const SizedBox(width: Space.md),
                    art,
                  ],
                ),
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
