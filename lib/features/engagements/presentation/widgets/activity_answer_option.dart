import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Full-width native answer target; choice is confirmed by the room snapshot.
class ActivityAnswerOption extends StatelessWidget {
  const ActivityAnswerOption({
    required this.index,
    required this.text,
    required this.selected,
    required this.onPressed,
  });

  final int index;
  final String text;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        key: ValueKey('activity-answer-$index'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: selected
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          foregroundColor: selected
              ? colors.onPrimaryContainer
              : colors.onSurface,
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
          shape: SadaShapes.medium,
          alignment: AlignmentDirectional.centerStart,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.sm,
          ),
        ),
        child: Row(
          spacing: Space.sm,
          children: [
            Expanded(child: Text(text)),
            if (selected) const Icon(Icons.check, size: 20),
          ],
        ),
      ),
    );
  }
}

class ActivityRevealedAnswer extends StatelessWidget {
  const ActivityRevealedAnswer({
    required this.text,
    required this.correct,
    required this.chosenWrong,
    super.key,
  });

  final String text;
  final bool correct;
  final bool chosenWrong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final success = SadaAccent.positive.colors(colors);
    final background = correct
        ? success.container
        : chosenWrong
        ? colors.errorContainer
        : colors.surfaceContainer;
    final foreground = correct
        ? success.onContainer
        : chosenWrong
        ? colors.onErrorContainer
        : colors.onSurfaceVariant;
    return Material(
      color: background,
      shape: SadaShapes.medium,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
        child: Row(
          spacing: Space.sm,
          children: [
            Expanded(
              child: Text(
                text,
                style: context.text.labelLarge?.copyWith(color: foreground),
                semanticsLabel: correct
                    ? '$text, ${context.l.correctAnswer}'
                    : chosenWrong
                    ? '$text, ${context.l.incorrectAnswer}'
                    : text,
              ),
            ),
            if (correct || chosenWrong)
              Icon(
                correct ? Icons.check : Icons.close,
                color: foreground,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
