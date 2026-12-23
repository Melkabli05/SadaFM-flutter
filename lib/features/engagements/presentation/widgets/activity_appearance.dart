import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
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

/// A small, recognisable identity using Google's actual Material shape library.
ShapeBorder activityGlyphShape(String? code) => MaterialShapeBorder(
  shape: switch (code) {
    'HOT_SEAT' => MaterialShapes.softBurst,
    'QUIZ_ROUND' => MaterialShapes.cookie6Sided,
    'WORD_CHALLENGE' => MaterialShapes.gem,
    'TWO_TRUTHS' => MaterialShapes.clover4Leaf,
    'FINISH_SENTENCE' => MaterialShapes.arch,
    'POLL' => MaterialShapes.square,
    _ => MaterialShapes.circle,
  },
);

class ActivityGlyph extends StatelessWidget {
  const ActivityGlyph({required this.code, this.extent = 40, super.key});
  final String? code;
  final double extent;

  @override
  Widget build(BuildContext context) {
    final tone = activityAccent(code).colors(context.colors);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: extent,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: tone.onContainer,
            shape: activityGlyphShape(code),
          ),
          child: Icon(
            activityIcon(code),
            size: extent * .54,
            color: tone.container,
          ),
        ),
      ),
    );
  }
}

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
      ActivityGlyph(code: code),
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
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Text(
          prompt,
          style: context.text.roomActivityPrompt?.copyWith(
            color: tone.onContainer,
            fontWeight: FontWeight.w600,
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
            minHeight: Space.sm,
            borderRadius: BorderRadius.circular(Space.xs),
            color: activityAccent(code).colors(context.colors).ink,
            backgroundColor: context.colors.surfaceContainerHighest,
            stopIndicatorColor: activityAccent(code).colors(context.colors).ink,
            stopIndicatorRadius: 2,
            trackGap: 4,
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
    this.detailLines = 1,
    this.countdown,
    this.onStandings,
    this.onPrimaryAction,
    this.primaryActionLabel,
    this.contained = false,
    super.key,
  });

  final String? code, detail, status;
  final int detailLines;
  final Widget? countdown;
  final String title;
  final VoidCallback onOpen;
  final VoidCallback? onPrimaryAction, onStandings;
  final String? primaryActionLabel;
  final bool contained;

  @override
  Widget build(BuildContext context) {
    final tone = activityAccent(code).colors(Theme.of(context).colorScheme);
    final header = ListTile(
      minTileHeight: Space.xxxxl,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: Space.sm,
      ),
      horizontalTitleGap: Space.sm,
      textColor: tone.onContainer,
      titleTextStyle: context.text.labelLarge?.copyWith(
        color: tone.onContainer,
        fontWeight: FontWeight.w700,
      ),
      subtitleTextStyle: context.text.roomActivityPrompt?.copyWith(
        color: tone.onContainer,
        fontWeight: FontWeight.w600,
      ),
      // Place the identity in the header, leaving the full prompt width below.
      title: LayoutBuilder(
        builder: (context, bounds) {
          final label = primaryActionLabel ?? status;
          final largeText = SadaLayout.stacksForLargeText(context);
          final titleText = Text(
            title,
            semanticsLabel: largeText && label != null
                ? '$title · $label'
                : null,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
          final statusText = label == null
              ? null
              : Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall?.copyWith(
                    color: tone.onContainer,
                    fontWeight: FontWeight.w700,
                  ),
                );
          final narrow =
              bounds.maxWidth < 205 || SadaLayout.stacksForLargeText(context);
          return Row(
            spacing: Space.sm,
            children: [
              if (onPrimaryAction != null)
                IconButton(
                  key: const ValueKey('room-expand-activity'),
                  tooltip: context.l.roomFocusActivity,
                  onPressed: onOpen,
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  padding: EdgeInsets.zero,
                  icon: ActivityGlyph(code: code, extent: 32),
                )
              else
                ActivityGlyph(code: code, extent: 32),
              Expanded(
                child: narrow
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [titleText, if (!largeText) ?statusText],
                      )
                    : Row(
                        spacing: Space.xs,
                        children: [
                          Expanded(child: titleText),
                          if (statusText != null)
                            Flexible(
                              child: DecoratedBox(
                                decoration: ShapeDecoration(
                                  color: context.colors.surface.withValues(
                                    alpha: .7,
                                  ),
                                  shape: SadaShapes.pill,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Space.sm,
                                    vertical: Space.xxs,
                                  ),
                                  child: statusText,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
      subtitle: detail == null || detail!.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Text(
                detail!,
                maxLines: SadaLayout.stacksForLargeText(context)
                    ? 1
                    : detailLines,
                overflow: TextOverflow.ellipsis,
              ),
            ),
      trailing: countdown == null && onStandings == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.xxs,
              children: [
                ?countdown,
                if (onStandings != null)
                  IconButton(
                    key: const ValueKey('room-activity-standings'),
                    tooltip: context.l.roomStandings,
                    icon: const Icon(Icons.leaderboard_outlined),
                    onPressed: onStandings,
                    color: tone.onContainer,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                  ),
              ],
            ),
      onTap: onPrimaryAction ?? onOpen,
    );
    return contained
        ? header
        : Card.filled(
            margin: EdgeInsets.zero,
            color: tone.container,
            shape: SadaShapes.expressiveSurface,
            child: header,
          );
  }
}

/// The alternate activity is a named action when space allows. Keep a
/// native 48dp target and tooltip when text has to remain compact.
class RoomActivitySwitch extends StatelessWidget {
  const RoomActivitySwitch({
    required this.code,
    required this.label,
    required this.onPressed,
    this.showLabel = false,
    super.key,
  });

  final String? code;
  final String label;
  final bool showLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final labeled = showLabel && !SadaLayout.stacksForLargeText(context);
    final tone = activityAccent(code).colors(context.colors);
    final text = Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
    );
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: SizedBox(
          width: labeled ? 96 : 48,
          child: CupertinoButton(
            minimumSize: const Size.square(48),
            color: tone.container,
            foregroundColor: tone.onContainer,
            padding: const EdgeInsets.all(Space.sm),
            onPressed: onPressed,
            child: labeled
                ? DefaultTextStyle.merge(
                    style: context.text.labelMedium!.copyWith(
                      color: tone.onContainer,
                    ),
                    child: text,
                  )
                : Icon(activityIcon(code), semanticLabel: label),
          ),
        ),
      );
    }
    if (labeled) {
      return Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: SizedBox(
          width: 96,
          child: FilledButton.tonal(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              sizeVariant: ButtonSizeVariant.small,
              shapeVariant: ButtonShapeVariant.square,
              minimumSize: const Size.square(48),
              padding: const EdgeInsets.all(Space.xs),
              backgroundColor: tone.container,
              foregroundColor: tone.onContainer,
              textStyle: context.text.labelMedium,
            ),
            child: text,
          ),
        ),
      );
    }
    return IconButton.filledTonal(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(activityIcon(code)),
      style: IconButton.styleFrom(
        sizeVariant: ButtonSizeVariant.small,
        shapeVariant: ButtonShapeVariant.square,
        minimumSize: const Size.square(48),
        backgroundColor: tone.container,
        foregroundColor: tone.onContainer,
      ),
    );
  }
}

/// Compact rail shared across actual and sample rooms. The alternate action
/// sits by the heading rather than taking space away from the voting targets.
class RoomActivityRail extends StatelessWidget {
  const RoomActivityRail({
    required this.peek,
    this.alternate,
    this.inlineContent,
    this.code,
    super.key,
  });

  final Widget peek;
  final Widget? alternate, inlineContent;
  final String? code;

  @override
  Widget build(BuildContext context) {
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xs,
      children: [
        Expanded(child: peek),
        if (alternate != null)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: inlineContent == null ? 0 : Space.xs,
              end: inlineContent == null ? 0 : Space.xs,
            ),
            child: alternate!,
          ),
      ],
    );
    if (inlineContent == null) return header;
    final tone = activityAccent(code).colors(context.colors);
    return Card.filled(
      key: const ValueKey('room-contained-activity'),
      semanticContainer: false,
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.expressiveSurface,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.sm,
              Space.xxs,
              Space.sm,
              Space.sm,
            ),
            child: inlineContent!,
          ),
        ],
      ),
    );
  }
}

/// Presentation of a confirmed server deadline only. Never advances a round,
/// reveals an answer or closes a poll locally.
class ActivityCountdown extends StatefulWidget {
  const ActivityCountdown({
    required this.endsAt,
    required this.now,
    this.startedAt,
    this.compact = true,
    super.key,
  });
  final int endsAt;
  final int? startedAt;
  final int Function() now;
  final bool compact;

  @override
  State<ActivityCountdown> createState() => _ActivityCountdownState();
}

class _ActivityCountdownState extends State<ActivityCountdown> {
  Timer? _timer;

  int get _seconds =>
      ((widget.endsAt - widget.now()) / 1000).ceil().clamp(0, 3600);

  void _schedule() {
    _timer?.cancel();
    if (_seconds == 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds == 0) timer.cancel();
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(ActivityCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAt != widget.endsAt ||
        (_timer?.isActive != true && _seconds > 0)) {
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _seconds;
    final urgent = seconds <= 10;
    final color = urgent
        ? context.colors.onErrorContainer
        : context.colors.onSurfaceVariant;
    final background = urgent
        ? context.colors.errorContainer
        : context.colors.surfaceContainerHighest;
    final label = context.l.roomStageInviteTimeLeft(seconds);
    final started = widget.startedAt;
    final progress = started != null && widget.endsAt > started
        ? ((widget.endsAt - widget.now()) / (widget.endsAt - started)).clamp(
            0.0,
            1.0,
          )
        : null;
    final time = Semantics(
      label: label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: SadaMotion.duration(context, SadaMotion.fast),
        decoration: ShapeDecoration(color: background, shape: SadaShapes.pill),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xs,
        ),
        child: Text(
          '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
          style: context.text.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
    if (progress == null) return time;
    if (widget.compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          time,
          const SizedBox(height: 2),
          SizedBox(
            width: 48,
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: progress,
                color: urgent ? context.colors.error : context.colors.primary,
                minHeight: 4,
                trackGap: 2,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      );
    }
    return Row(
      spacing: Space.sm,
      children: [
        Expanded(
          child: ExcludeSemantics(
            child: LinearProgressIndicator(
              value: progress,
              color: urgent ? context.colors.error : context.colors.primary,
              minHeight: Space.sm,
              trackGap: 4,
              borderRadius: BorderRadius.circular(Space.xs),
            ),
          ),
        ),
        time,
      ],
    );
  }
}
