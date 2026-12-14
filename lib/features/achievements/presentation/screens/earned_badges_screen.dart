import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/achievements/models/engagement_progress.dart';
import 'package:sadafm_mobile/features/achievements/presentation/providers/earned_badges.dart';

class EarnedBadgesScreen extends ConsumerStatefulWidget {
  const EarnedBadgesScreen({super.key});

  @override
  ConsumerState<EarnedBadgesScreen> createState() => _EarnedBadgesScreenState();
}

class _EarnedBadgesScreenState extends ConsumerState<EarnedBadgesScreen>
    with RestorationMixin {
  final RestorableString _filter = RestorableString('all');

  @override
  String? get restorationId => 'earned_badges';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_filter, 'filter');
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(earnedProgressProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l.achievements)),
      body: SafeArea(
        child: progress.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => RequestFeedback(
            error,
            () => ref.invalidate(earnedProgressProvider),
          ),
          data: (value) => RefreshIndicator(
            onRefresh: () => ref.refresh(earnedProgressProvider.future),
            child: PageBody(
              children: [
                EarnedBadgesView(
                  progress: value,
                  filter: _filter.value,
                  onFilterChanged: (filter) =>
                      setState(() => _filter.value = filter),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EarnedBadgesView extends StatelessWidget {
  const EarnedBadgesView({
    required this.progress,
    required this.filter,
    required this.onFilterChanged,
    super.key,
  });

  final EngagementProgress progress;
  final String filter;
  final ValueChanged<String> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final badges = progress.badges
        .where((badge) {
          return switch (filter) {
            'earned' => badge.unlocked,
            'words' => badge.category == 'word_clues',
            'room' => badge.category == 'consistency',
            _ => true,
          };
        })
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProgressSummary(progress: progress),
        const SizedBox(height: Space.lg),
        _PracticeMetrics(progress: progress),
        const SizedBox(height: Space.lg),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'all', label: Text(context.l.all)),
              ButtonSegment(value: 'earned', label: Text(context.l.earned)),
              ButtonSegment(value: 'words', label: Text(context.l.words)),
              ButtonSegment(value: 'room', label: Text(context.l.room)),
            ],
            selected: {filter},
            showSelectedIcon: false,
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) onFilterChanged(selection.first);
            },
          ),
        ),
        const SizedBox(height: Space.lg),
        if (badges.isEmpty)
          EmptyContent(
            icon: Icons.workspace_premium_outlined,
            text: context.l.noBadges,
          )
        else
          for (final badge in badges) _AchievementRow(badge: badge),
      ],
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  const _ProgressSummary({required this.progress});

  final EngagementProgress progress;

  @override
  Widget build(BuildContext context) {
    final summary = progress.summary;
    final fraction = summary.totalCount == 0
        ? 0.0
        : (summary.unlockedCount / summary.totalCount).clamp(0.0, 1.0);

    return Card(
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.large,
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l.earnedAchievements(
                summary.unlockedCount,
                summary.totalCount,
              ),
              style: context.text.titleLarge,
            ),
            const SizedBox(height: Space.sm),
            LinearProgressIndicator(value: fraction),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Icon(Icons.stars_outlined, color: context.colors.tertiary),
                const SizedBox(width: Space.sm),
                Text('${progress.totalPoints}', style: context.text.titleLarge),
                const SizedBox(width: Space.xs),
                Text(
                  context.l.totalPoints,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PracticeMetrics extends StatelessWidget {
  const _PracticeMetrics({required this.progress});

  final EngagementProgress progress;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.lg,
    runSpacing: Space.md,
    children: [
      _Metric(value: progress.wordSolvesCount, label: context.l.wordsSolved),
      _Metric(value: progress.quizCorrectCount, label: context.l.quizAnswers),
      _Metric(
        value: progress.activitiesParticipatedCount,
        label: context.l.activitiesJoined,
      ),
      _Metric(value: progress.activeDaysCount, label: context.l.daysActive),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 140,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$value', style: context.text.titleLarge),
        Text(
          label,
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({required this.badge});

  final AchievementBadge badge;

  @override
  Widget build(BuildContext context) {
    final unlocked = badge.unlocked;
    final icon = unlocked ? _badgeIcon(badge.icon) : Icons.lock_outline;
    final category = badge.category == 'word_clues'
        ? context.l.words
        : context.l.room;
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.symmetric(vertical: Space.xs),
      minVerticalPadding: Space.sm,
      leading: Container(
        width: 56,
        height: 56,
        decoration: ShapeDecoration(
          color: unlocked
              ? context.colors.tertiaryContainer
              : context.colors.surfaceContainerHigh,
          shape: unlocked ? SadaShapes.badge : SadaShapes.extraExtraLarge,
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          color: unlocked
              ? context.colors.onTertiaryContainer
              : context.colors.onSurfaceVariant,
        ),
      ),
      title: Text(
        badge.title,
        style: context.text.titleMedium?.copyWith(
          color: unlocked
              ? context.colors.onSurface
              : context.colors.onSurfaceVariant,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(badge.description),
          const SizedBox(height: Space.xs),
          Text(
            unlocked
                ? context.l.earned
                : context.l.achievementProgressCount(
                    badge.current,
                    badge.target,
                  ),
            style: context.text.labelMedium,
          ),
          if (!unlocked) ...[
            const SizedBox(height: Space.xs),
            LinearProgressIndicator(
              value: (badge.progressPercent / 100).clamp(0.0, 1.0),
            ),
          ],
          const SizedBox(height: Space.xs),
          Text(
            category,
            style: context.text.labelSmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  IconData _badgeIcon(String name) => switch (name) {
    'spellcheck' => Icons.spellcheck,
    'bolt' => Icons.bolt,
    'trending_up' => Icons.trending_up,
    'menu_book' => Icons.menu_book,
    'quiz' => Icons.quiz,
    'psychology' => Icons.psychology,
    'forum' => Icons.forum,
    'how_to_vote' => Icons.how_to_vote,
    'edit_note' => Icons.edit_note,
    'calendar_month' => Icons.calendar_month,
    _ => Icons.workspace_premium,
  };
}
