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

/// Keep the server's exact mask intact, including connected Arabic script.
class WordClueBoard extends StatelessWidget {
  const WordClueBoard({required this.mask, required this.language, super.key});
  final String mask, language;
  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.ocean.colors(context.colors);
    final code = language.toLowerCase().split(RegExp('[-_]')).first;
    return Card.filled(
      color: tone.container,
      shape: SadaShapes.expressiveSurface,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Text(
          mask,
          key: const ValueKey('activity-word-board'),
          textAlign: TextAlign.center,
          textDirection: const {'ar', 'fa', 'he', 'ur'}.contains(code)
              ? TextDirection.rtl
              : TextDirection.ltr,
          style: context.text.titleLarge?.copyWith(
            color: tone.onContainer,
            fontWeight: FontWeight.w700,
            letterSpacing: const {'ar', 'fa', 'he', 'ur'}.contains(code)
                ? 0
                : 2,
          ),
        ),
      ),
    );
  }
}
