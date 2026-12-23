import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';

/// Visual identity only; eligibility, answers and scores remain server-owned.
SadaAccent activityAccent(String? code) => switch (code) {
  'HOT_SEAT' => SadaAccent.coral,
  'QUIZ_ROUND' => SadaAccent.lavender,
  'WORD_CHALLENGE' => SadaAccent.ocean,
  'TWO_TRUTHS' => SadaAccent.rose,
  'FINISH_SENTENCE' => SadaAccent.periwinkle,
  'POLL' => SadaAccent.amber,
  _ => SadaAccent.lavender,
};

IconData activityIcon(String? code) => switch (code) {
  'HOT_SEAT' => Icons.local_fire_department_outlined,
  'QUIZ_ROUND' => Icons.bolt_outlined,
  'WORD_CHALLENGE' => Icons.translate,
  'TWO_TRUTHS' => Icons.theater_comedy_outlined,
  'FINISH_SENTENCE' => Icons.auto_stories_outlined,
  'POLL' => Icons.poll_outlined,
  _ => Icons.interests_outlined,
};

/// One concise explanation appears in setup, not repeatedly in the game.
String activityRule(BuildContext context, String code) => switch (code) {
  'HOT_SEAT' => context.l.activityRuleHotSeat,
  'QUIZ_ROUND' => context.l.activityRuleQuiz,
  'WORD_CHALLENGE' => context.l.activityRuleWord,
  'TWO_TRUTHS' => context.l.activityRuleTruths,
  'FINISH_SENTENCE' => context.l.activityRuleStory,
  'POLL' => context.l.activityRulePoll,
  _ => '',
};

/// The same identity and readable prompt hierarchy in live and preview.
class ActivityHeading extends StatelessWidget {
  const ActivityHeading({
    required this.code,
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String? code, subtitle;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Space.sm,
    children: [
      SadaAccentIcon(icon: activityIcon(code), accent: activityAccent(code)),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: context.text.roomSectionTitle),
            ),
            if (subtitle != null)
              Text(subtitle!, style: context.text.bodySmall),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

class ActivityPromptCard extends StatelessWidget {
  const ActivityPromptCard({
    required this.code,
    required this.prompt,
    super.key,
  });

  final String? code;
  final String prompt;

  @override
  Widget build(BuildContext context) {
    final tone = activityAccent(code).colors(context.colors);
    return Card.filled(
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.medium,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Text(
          prompt,
          style: context.text.roomActivityPrompt?.copyWith(
            color: tone.onContainer,
          ),
        ),
      ),
    );
  }
}

/// Position within a server-confirmed sequence, not a fabricated timer.
class ActivityRoundProgress extends StatelessWidget {
  const ActivityRoundProgress({
    required this.current,
    required this.total,
    required this.label,
    required this.code,
    super.key,
  });

  final int current, total;
  final String label, code;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Space.xs,
    children: [
      Text(label, style: context.text.bodySmall),
      if (current > 0 && total >= current)
        ExcludeSemantics(
          child: LinearProgressIndicator(
            key: const ValueKey('activity-round-progress'),
            value: current / total,
            minHeight: Space.xs,
            borderRadius: BorderRadius.circular(Space.xs),
            color: activityAccent(code).colors(context.colors).ink,
            backgroundColor: context.colors.surfaceContainerHighest,
            stopIndicatorColor: Colors.transparent,
            trackGap: 0,
          ),
        ),
    ],
  );
}

extension DemoActivityPresentation on DemoActivity {
  String get code => switch (this) {
    DemoActivity.quiz => 'QUIZ_ROUND',
    DemoActivity.wordClue => 'WORD_CHALLENGE',
    DemoActivity.hotSeat => 'HOT_SEAT',
    DemoActivity.twoTruths => 'TWO_TRUTHS',
    DemoActivity.storyChain => 'FINISH_SENTENCE',
    DemoActivity.poll => 'POLL',
  };

  String label(BuildContext context) => switch (this) {
    DemoActivity.quiz => context.l.quiz,
    DemoActivity.wordClue => context.l.wordClue,
    DemoActivity.hotSeat => context.l.hotSeat,
    DemoActivity.twoTruths => context.l.twoTruths,
    DemoActivity.storyChain => context.l.storyChain,
    DemoActivity.poll => context.l.poll,
  };
}

/// Compact web-parity preview: show the current task, not an entire game.
class RoomActivityPeek extends StatelessWidget {
  const RoomActivityPeek({
    required this.code,
    required this.title,
    required this.onOpen,
    this.detail,
    this.status,
    super.key,
  });

  final String? code, detail, status;
  final String title;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tone = activityAccent(code).colors(Theme.of(context).colorScheme);
    return Card.filled(
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.large,
      child: ListTile(
        minTileHeight: Space.xxxxl,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: Space.md,
        ),
        leading: Icon(activityIcon(code), color: tone.onContainer),
        textColor: tone.onContainer,
        titleTextStyle: Theme.of(context).textTheme.roomSectionTitle,
        subtitleTextStyle: Theme.of(context).textTheme.bodySmall,
        title: Row(
          spacing: Space.xs,
          children: [
            Expanded(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (status case final label?)
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: tone.onContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        subtitle: detail == null || detail!.isEmpty
            ? null
            : Text(detail!, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Icon(Icons.open_in_full, color: tone.onContainer, size: 20),
        onTap: onOpen,
      ),
    );
  }
}
