import 'package:sadafm_mobile/design_system/content_sheet.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/achievements/models/engagement_progress.dart';
import 'package:sadafm_mobile/features/achievements/presentation/providers/earned_badges.dart';
import 'package:sadafm_mobile/features/achievements/presentation/widgets/achievement_icon.dart';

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
      appBar: AppBar(title: Text(context.l.profileYourProgress)),
      body: SafeArea(
        child: progress.when(
          loading: () =>
              const Center(child: SadaLoadingIndicator(showLabel: true)),
          error: (error, stackTrace) => RequestFeedback(
            error,
            () => ref.invalidate(earnedProgressProvider),
          ),
          data: (value) => RefreshIndicator.adaptive(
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
        if (progress.wordSolvesCount > 0 ||
            progress.quizCorrectCount > 0 ||
            progress.activitiesParticipatedCount > 0 ||
            progress.activeDaysCount > 0) ...[
          const SizedBox(height: Space.lg),
          _PracticeMetrics(progress: progress),
        ],
        const SizedBox(height: Space.lg),
        Wrap(
          spacing: Space.xs,
          runSpacing: Space.xs,
          children: [
            for (final (value, label) in [
              ('all', context.l.all),
              ('earned', context.l.earned),
              ('words', context.l.words),
              ('room', context.l.room),
            ])
              ChoiceChip(
                key: ValueKey('achievement-filter-$value'),
                label: Text(label),
                selected: value == filter,
                selectedColor: context.colors.tertiaryContainer,
                checkmarkColor: context.colors.onTertiaryContainer,
                labelStyle: context.text.labelLarge?.copyWith(
                  color: value == filter
                      ? context.colors.onTertiaryContainer
                      : context.colors.onSurfaceVariant,
                ),
                showCheckmark: true,
                shape: value == filter ? SadaShapes.pill : SadaShapes.small,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                chipAnimationStyle: SadaMotion.shouldReduceMotion(context)
                    ? ChipAnimationStyle(
                        enableAnimation: AnimationStyle.noAnimation,
                        selectAnimation: AnimationStyle.noAnimation,
                        avatarDrawerAnimation: AnimationStyle.noAnimation,
                      )
                    : null,
                onSelected: (_) => onFilterChanged(value),
              ),
          ],
        ),
        const SizedBox(height: Space.lg),
        if (badges.isEmpty)
          EmptyContent(
            icon: Icons.workspace_premium_outlined,
            text: context.l.noBadges,
          )
        else
          LayoutBuilder(
            builder: (context, bounds) {
              final columns =
                  SadaLayout.stacksForLargeText(context) ||
                      bounds.maxWidth < 320
                  ? 1
                  : bounds.maxWidth >= 660
                  ? 3
                  : 2;
              final width =
                  (bounds.maxWidth - (columns - 1) * Space.sm) / columns;
              return Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final badge in badges)
                    SizedBox(
                      width: width,
                      child: _AchievementTile(badge: badge),
                    ),
                ],
              );
            },
          ),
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

    return Card.filled(
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.large,
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final ratio = SizedBox.square(
              dimension: 92,
              child: ExcludeSemantics(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: fraction,
                      strokeWidth: 8,
                      color: context.colors.tertiary,
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.sm),
                        child: Text(
                          '${summary.unlockedCount}/${summary.totalCount}',
                          textAlign: TextAlign.center,
                          style: context.text.labelLarge,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            final labels = Column(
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
                Wrap(
                  spacing: Space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(Icons.stars_outlined, color: context.colors.tertiary),
                    Text(
                      '${progress.totalPoints}',
                      style: context.text.titleMedium,
                    ),
                    Text(context.l.totalPoints, style: context.text.bodyMedium),
                  ],
                ),
              ],
            );
            if (bounds.maxWidth < 244 ||
                SadaLayout.stacksForLargeText(context)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.sm,
                children: [labels, ratio],
              );
            }
            return Row(
              spacing: Space.md,
              children: [
                Expanded(child: labels),
                ratio,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PracticeMetrics extends StatelessWidget {
  const _PracticeMetrics({required this.progress});

  final EngagementProgress progress;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Space.sm,
    children: [
      Semantics(
        header: true,
        child: Text(
          context.l.profilePracticeSoFar,
          style: context.text.titleMedium,
        ),
      ),
      Wrap(
        spacing: Space.lg,
        runSpacing: Space.md,
        children: [
          _Metric(
            value: progress.wordSolvesCount,
            label: context.l.wordsSolved,
          ),
          _Metric(
            value: progress.quizCorrectCount,
            label: context.l.quizAnswers,
          ),
          _Metric(
            value: progress.activitiesParticipatedCount,
            label: context.l.activitiesJoined,
          ),
          _Metric(value: progress.activeDaysCount, label: context.l.daysActive),
        ],
      ),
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

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.badge});

  final AchievementBadge badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final unlocked = badge.unlocked;
    return Card.filled(
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLow,
      shape: SadaShapes.large,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showSadaContentSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (context) => SafeArea(
            top: false,
            child: SingleChildScrollView(
              controller: sadaSheetScrollController(context),
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.sm,
                children: [
                  Text(
                    badge.category == 'word_clues'
                        ? context.l.words
                        : context.l.room,
                    style: context.text.labelLarge,
                  ),
                  Semantics(
                    header: true,
                    child: Text(badge.title, style: context.text.titleLarge),
                  ),
                  Text(badge.description),
                  _AchievementStatus(badge: badge),
                ],
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.sm,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: ShapeDecoration(
                  color: unlocked
                      ? colors.tertiaryContainer
                      : colors.surfaceContainerHigh,
                  shape: unlocked
                      ? SadaShapes.badge
                      : SadaShapes.extraExtraLarge,
                ),
                alignment: Alignment.center,
                child: ExcludeSemantics(
                  child: Icon(
                    achievementIcon(badge.icon),
                    color: unlocked
                        ? colors.onTertiaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(badge.title, style: context.text.titleMedium),
              Text(badge.description),
              _AchievementStatus(badge: badge),
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievementStatus extends StatelessWidget {
  const _AchievementStatus({required this.badge});

  final AchievementBadge badge;

  @override
  Widget build(BuildContext context) {
    if (badge.unlocked) {
      return SadaStatusCue(
        icon: Icons.check_circle_outline,
        label: context.l.earned,
        color: SadaAccent.positive.colors(context.colors).ink,
      );
    }
    final label = context.l.achievementProgressCount(
      badge.current,
      badge.target,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.xs,
      children: [
        LinearProgressIndicator(
          value: (badge.progressPercent / 100).clamp(0.0, 1.0),
          minHeight: 8,
          trackGap: 4,
          color: context.colors.tertiary,
          semanticsLabel: "${badge.title}, $label",
        ),
        ExcludeSemantics(child: Text(label, style: context.text.labelMedium)),
      ],
    );
  }
}
