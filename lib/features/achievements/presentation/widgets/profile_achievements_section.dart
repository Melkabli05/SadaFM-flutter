import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/achievements/models/engagement_progress.dart';
import 'package:sadafm_mobile/features/achievements/presentation/providers/earned_badges.dart';
import 'package:sadafm_mobile/features/achievements/presentation/widgets/achievement_icon.dart';

class ProfileAchievementsSection extends ConsumerWidget {
  const ProfileAchievementsSection({required this.onOpenGallery, super.key});

  final VoidCallback onOpenGallery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(earnedProgressProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.sm,
      children: [
        Row(
          spacing: Space.sm,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  context.l.achievements,
                  style: context.text.sectionTitle,
                ),
              ),
            ),
            Flexible(
              child: TextButton(
                key: const ValueKey('profile-view-achievements'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, Space.xxxxl),
                ),
                onPressed: onOpenGallery,
                child: Text(context.l.profileViewAllAchievements),
              ),
            ),
          ],
        ),
        progress.when(
          loading: () => const Center(
            child: SadaLoadingIndicator(expressive: true, showLabel: true),
          ),
          error: (_, _) => Text(
            context.l.profileAchievementsUnavailable,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          data: (value) => _EarnedTiles(
            badges: value.badges
                .where((badge) => badge.unlocked)
                .take(3)
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _EarnedTiles extends StatelessWidget {
  const _EarnedTiles({required this.badges});

  final List<AchievementBadge> badges;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) {
      return Text(
        context.l.noBadges,
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = SadaLayout.stacksForLargeText(context, at: 14) ? 2 : 3;
        final width =
            (constraints.maxWidth - Space.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.md,
          children: [
            for (final badge in badges)
              SizedBox(
                key: ValueKey('profile-achievement-${badge.id}'),
                width: width,
                child: Column(
                  spacing: Space.xs,
                  children: [
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: _tone(badge).colors(context.colors).container,
                        shape: SadaShapes.badge,
                      ),
                      child: SizedBox.square(
                        dimension: 64,
                        child: ExcludeSemantics(
                          child: Icon(
                            achievementIcon(badge.icon),
                            color: _tone(badge)
                                .colors(context.colors)
                                .onContainer,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      badge.title,
                      style: context.text.labelLarge,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  SadaAccent _tone(AchievementBadge badge) => switch (badge.id) {
    'first_word_solve' ||
    'consistent_days_3' ||
    'lexicon_regular' => SadaAccent.ocean,
    'word_streak_3' || 'truth_spotter_3' => SadaAccent.rose,
    'poll_contributor' => SadaAccent.amber,
    'story_builder' => SadaAccent.positive,
    'quiz_streak_3' => SadaAccent.rose,
    _ => SadaAccent.lavender,
  };
}
