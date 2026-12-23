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
    return Card.filled(
      key: const ValueKey('activity-result-summary'),
      margin: EdgeInsets.zero,
      color: tone.$1,
      shape: SadaShapes.medium,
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
                  child: Icon(
                    correct == true || bluffWin == true
                        ? Icons.check_circle_outline
                        : correct == false
                        ? Icons.info_outline
                        : Icons.poll_outlined,
                    color: tone.$2,
                  ),
                ),
                Expanded(
                  child: Text(
                    bluffWin == true
                        ? context.l.activityBluffWorked
                        : bluffWin == false && (votes ?? 0) > 0
                        ? context.l.activityBluffSpotted
                        : correct == true
                        ? context.l.activityResultCorrect
                        : correct == false
                        ? context.l.activityResultTryAgain
                        : context.l.activityResultsReady,
                    style: context.text.roomSectionTitle?.copyWith(
                      color: tone.$2,
                    ),
                  ),
                ),
                if (pointsEarned != null && pointsEarned > 0)
                  Text(
                    context.l.roomStandingPoints(pointsEarned),
                    style: context.text.labelLarge?.copyWith(color: tone.$2),
                  ),
              ],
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

/// Keep the server's exact mask intact, including connected Arabic script.
class WordClueBoard extends StatelessWidget {
  const WordClueBoard({required this.mask, required this.language, super.key});
  final String mask, language;
  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.ocean.colors(context.colors);
    final code = language.toLowerCase().split(RegExp('[-_]')).first;
    return Card.filled(
      color: context.colors.surfaceContainer,
      shape: SadaShapes.medium,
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
            letterSpacing: code == 'ar' ? 0 : 2,
          ),
        ),
      ),
    );
  }
}
