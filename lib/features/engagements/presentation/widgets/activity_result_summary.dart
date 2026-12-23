import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Only revealed activity data is passed here. Personal points and room-wide
/// counts come from the server; offline previews supply no fictitious score.
class ActivityResultSummary extends StatelessWidget {
  const ActivityResultSummary({
    required this.correct,
    this.points,
    this.totalVotes,
    this.correctCount,
    this.bluffWin,
    super.key,
  });
  final bool? correct, bluffWin;
  final int? points, totalVotes, correctCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final success = SadaAccent.positive.colors(colors);
    final tone = correct == true || bluffWin == true
        ? (success.container, success.onContainer)
        : correct == false
        ? (colors.errorContainer, colors.onErrorContainer)
        : (colors.surfaceContainer, colors.onSurface);
    final votes = totalVotes, correctVotes = correctCount;
    final pointsEarned = points;
    final positive = correct == true || bluffWin == true;
    final largeText = SadaLayout.stacksForLargeText(context);
    final hasPoints = pointsEarned != null && pointsEarned > 0;
    final headline = bluffWin == true
        ? context.l.activityBluffWorked
        : bluffWin == false && (votes ?? 0) > 0
        ? context.l.activityBluffSpotted
        : correct == true
        ? context.l.activityResultCorrect
        : correct == false
        ? context.l.activityResultTryAgain
        : context.l.activityResultsReady;
    return Card.filled(
      key: const ValueKey('activity-result-summary'),
      margin: EdgeInsets.zero,
      color: tone.$1,
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.xs,
          children: [
            Row(
              spacing: Space.sm,
              children: [
                ExcludeSemantics(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey((correct, bluffWin)),
                    tween: Tween(begin: .84, end: 1),
                    duration: SadaMotion.duration(context, SadaMotion.standard),
                    curve: SadaMotion.spatialCurve,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: SizedBox.square(
                      dimension: 44,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: tone.$2,
                          shape: MaterialShapeBorder(
                            shape: positive
                                ? MaterialShapes.cookie6Sided
                                : MaterialShapes.square,
                          ),
                        ),
                        child: Icon(
                          positive
                              ? Icons.check_rounded
                              : correct == false
                              ? Icons.info_outline
                              : Icons.poll_outlined,
                          color: tone.$1,
                          size: 25,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      headline,
                      style: context.text.roomSectionTitle?.copyWith(
                        color: tone.$2,
                      ),
                    ),
                  ),
                ),
                if (hasPoints && !largeText)
                  _PointsPill(
                    value: pointsEarned,
                    background: tone.$2,
                    foreground: tone.$1,
                  ),
              ],
            ),
            if (hasPoints && largeText)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _PointsPill(
                  value: pointsEarned,
                  background: tone.$2,
                  foreground: tone.$1,
                ),
              ),
            if (votes != null &&
                correctVotes != null &&
                votes > 0 &&
                correctVotes >= 0 &&
                correctVotes <= votes)
              Text(
                context.l.activityCorrectVotes(correctVotes, votes),
                style: context.text.bodySmall?.copyWith(color: tone.$2),
              ),
          ],
        ),
      ),
    );
  }
}

class _PointsPill extends StatelessWidget {
  const _PointsPill({
    required this.value,
    required this.background,
    required this.foreground,
  });
  final int value;
  final Color background, foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: background, shape: SadaShapes.pill),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.xs,
      ),
      child: Text(
        context.l.roomStandingPoints(value),
        style: context.text.labelLarge?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

/// Only the visible server mask is rendered. Latin puzzles use individual tiles;
/// connected scripts and long patterns keep the exact, readable original text.
class WordClueBoard extends StatelessWidget {
  const WordClueBoard({
    required this.mask,
    required this.language,
    this.compact = false,
    this.embedded = false,
    this.onGuess,
    super.key,
  });
  final String mask, language;
  final bool compact, embedded;
  final VoidCallback? onGuess;

  static bool isBlank(String value) => const {'_', '*', '•'}.contains(value);

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.ocean.colors(context.colors);
    final code = language.toLowerCase().split(RegExp('[-_]')).first;
    final rtl = const {'ar', 'fa', 'he', 'ur'}.contains(code);
    final groups = mask
        .split(RegExp(r'\s*/\s*'))
        .map(
          (group) => group.replaceAll(RegExp(r'\s+'), '').characters.toList(),
        )
        .where((group) => group.isNotEmpty)
        .toList();
    final tiles = groups.expand((group) => group).toList();
    // Never split joining glyphs or arbitrary scripts into isolated characters.
    final supported =
        !rtl &&
        tiles.isNotEmpty &&
        tiles.every(
          (tile) =>
              isBlank(tile) ||
              RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ0-9'’.-]+$").hasMatch(tile),
        );
    final tileSize = compact ? 32.0 : 40.0;
    final useTiles =
        supported &&
        tiles.length <= (compact ? 12 : 24) &&
        !SadaLayout.stacksForLargeText(context);
    final child = useTiles
        ? Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.sm,
            runSpacing: Space.xs,
            children: [
              for (final group in groups)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: Space.xxs,
                  runSpacing: Space.xxs,
                  children: [
                    for (final char in group)
                      AnimatedContainer(
                        duration: SadaMotion.duration(context, SadaMotion.fast),
                        constraints: BoxConstraints(
                          minWidth: tileSize,
                          minHeight: tileSize,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.xs,
                        ),
                        decoration: ShapeDecoration(
                          shape: isBlank(char)
                              ? SadaShapes.medium
                              : SadaShapes.pill,
                          color: isBlank(char)
                              ? context.colors.surface
                              : tone.onContainer,
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            isBlank(char) ? '–' : char,
                            style:
                                (compact
                                        ? context.text.labelLarge
                                        : context.text.titleMedium)
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: isBlank(char)
                                          ? tone.onContainer
                                          : tone.container,
                                    ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          )
        : Text(
            mask,
            textAlign: TextAlign.center,
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            maxLines: compact ? 2 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
            style: (compact ? context.text.labelLarge : context.text.titleLarge)
                ?.copyWith(
                  color: tone.onContainer,
                  fontWeight: FontWeight.w700,
                  letterSpacing: rtl ? 0 : 2,
                ),
          );
    final letters = Semantics(
      container: true,
      key: ValueKey(
        compact ? 'activity-word-board-compact' : 'activity-word-board',
      ),
      label: context.l.wordClueMasked(mask),
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.all(compact ? Space.xs : Space.md),
        child: child,
      ),
    );
    final content = onGuess == null
        ? letters
        : Row(
            spacing: Space.xs,
            children: [
              Expanded(child: letters),
              IconButton.filled(
                key: const ValueKey('word-clue-guess-action'),
                tooltip: context.l.yourGuess,
                onPressed: onGuess,
                icon: const Icon(Icons.edit_outlined, size: 20),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(48),
                  shapeVariant: ButtonShapeVariant.round,
                  backgroundColor: context.colors.primary,
                  foregroundColor: context.colors.onPrimary,
                ),
              ),
            ],
          );
    return embedded
        ? content
        : Card.filled(
            color: tone.container,
            shape: compact ? SadaShapes.medium : SadaShapes.expressiveSurface,
            margin: EdgeInsets.zero,
            child: content,
          );
  }
}

/// Last confirmed personal attempt; guess text is deliberately never read.
Map? ownWordGuess(Map<String, dynamic>? activity, String me) =>
    (activity?['wordGuesses'] is List
            ? activity!['wordGuesses'] as List
            : const [])
        .whereType<Map>()
        .where(
          (guess) =>
              guess['userId'] == me &&
              (guess['result'] == 'solved' || guess['result'] == 'miss'),
        )
        .lastOrNull;

class WordClueFeedback extends StatelessWidget {
  const WordClueFeedback({
    required this.solved,
    this.rank,
    this.points,
    super.key,
  });
  final bool solved;
  final int? rank, points;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = SadaAccent.positive.colors(colors);
    final label = [
      solved ? context.l.activityWordSolved : context.l.activityWordTryAgain,
      if (solved && rank != null && rank! > 0) context.l.wordClueRank(rank!),
      if (solved && points != null && points! > 0)
        context.l.roomStandingPoints(points!),
    ].join(' · ');
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: solved ? tone.container : colors.surfaceContainerHigh,
          shape: SadaShapes.medium,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.xs,
          ),
          child: Row(
            spacing: Space.xs,
            children: [
              Icon(
                solved ? Icons.check_circle_outline : Icons.restart_alt,
                size: 18,
                color: solved ? tone.onContainer : colors.onSurfaceVariant,
              ),
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium?.copyWith(
                    color: solved ? tone.onContainer : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explicit host controls. Parents supply fresh role-gated callbacks; no
/// hint, reveal or advancement is inferred from a local guess.
class WordClueHostActions extends StatelessWidget {
  const WordClueHostActions({
    this.showHint = false,
    this.showReveal = false,
    this.showNext = false,
    this.onHint,
    this.onReveal,
    this.onNext,
    super.key,
  });
  final bool showHint, showReveal, showNext;
  final VoidCallback? onHint, onReveal, onNext;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final controls = [
        if (showHint)
          (
            key: 'word-clue-quick-hint',
            label: context.l.wordClueHintAction,
            description: context.l.wordHint,
            icon: Icons.lightbulb_outline,
            onPressed: onHint,
            kind: 0,
          ),
        if (showReveal)
          (
            key: 'word-clue-quick-reveal',
            label: context.l.wordClueRevealAction,
            description: context.l.revealAnswer,
            icon: Icons.visibility_outlined,
            onPressed: onReveal,
            kind: 1,
          ),
        if (showNext)
          (
            key: 'word-clue-quick-next',
            label: context.l.nextWordInChain,
            description: context.l.nextWordInChain,
            icon: Icons.arrow_forward_rounded,
            onPressed: onNext,
            kind: 2,
          ),
      ];
      if (controls.isEmpty) return const SizedBox.shrink();
      final width =
          (bounds.maxWidth - (controls.length - 1) * Space.xxs) /
          controls.length;
      final horizontal =
          controls.length > 1 &&
          !SadaLayout.stacksForLargeText(context) &&
          controls.every((control) {
            final painter = TextPainter(
              text: TextSpan(
                text: control.label,
                style: context.text.labelLarge,
              ),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final fits = painter.width + 48 <= width;
            painter.dispose();
            return fits;
          });
      Widget button(int index) {
        final control = controls[index];
        final shape = controls.length == 1
            ? SadaShapes.pill
            : horizontal
            ? (index == 0
                  ? SadaShapes.actionGroupStart
                  : SadaShapes.actionGroupEnd)
            : (index == 0
                  ? SadaShapes.connectedTop
                  : SadaShapes.connectedBottom);
        final style =
            FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: Space.sm,
                vertical: Space.xs,
              ),
              textStyle: context.text.labelLarge,
              backgroundColor: control.kind == 0
                  ? context.colors.surface
                  : null,
              foregroundColor: control.kind == 0
                  ? context.colors.primary
                  : null,
              animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            ).copyWith(
              shape: SadaShapes.press(
                context,
                rest: shape,
                pressed: SadaShapes.medium,
              ),
            );
        final label = Text(
          control.label,
          semanticsLabel: control.description,
          textAlign: TextAlign.center,
        );
        final key = ValueKey(control.key);
        return Tooltip(
          message: control.description,
          excludeFromSemantics: true,
          child: control.kind == 1
              ? OutlinedButton.icon(
                  key: key,
                  onPressed: control.onPressed,
                  icon: Icon(control.icon, size: 18),
                  label: label,
                  style:
                      OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.sm,
                          vertical: Space.xs,
                        ),
                        foregroundColor: context.colors.onPrimaryContainer,
                        side: BorderSide(color: context.colors.outline),
                        animationDuration: SadaMotion.duration(
                          context,
                          SadaMotion.fast,
                        ),
                      ).copyWith(
                        shape: SadaShapes.press(
                          context,
                          rest: shape,
                          pressed: SadaShapes.medium,
                        ),
                      ),
                )
              : FilledButton.icon(
                  key: key,
                  onPressed: control.onPressed,
                  icon: Icon(control.icon, size: 18),
                  label: label,
                  style: style,
                ),
        );
      }

      return horizontal
          ? Row(
              spacing: Space.xxs,
              children: [
                for (var i = 0; i < controls.length; i++)
                  Expanded(child: button(i)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: Space.xxs,
              children: [for (var i = 0; i < controls.length; i++) button(i)],
            );
    },
  );
}
