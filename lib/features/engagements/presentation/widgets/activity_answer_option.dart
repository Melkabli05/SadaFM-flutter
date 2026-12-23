import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Full-width native answer target; choice is confirmed by the room snapshot.
class ActivityAnswerOption extends StatelessWidget {
  const ActivityAnswerOption({
    required this.index,
    required this.text,
    required this.selected,
    required this.onPressed,
    this.pending = false,
    this.groupShape = SadaShapes.medium,
    super.key,
  }) : poll = false,
       results = false,
       count = null,
       total = null,
       optionKey = null;

  const ActivityAnswerOption.poll({
    required this.optionKey,
    required this.text,
    required this.selected,
    required this.onPressed,
    this.count,
    this.total,
    this.results = false,
    this.pending = false,
    this.groupShape = SadaShapes.medium,
    super.key,
  }) : index = null,
       poll = true;

  final int? index;
  final Key? optionKey;
  final String text;
  final bool selected, poll, results, pending;
  final int? count, total;
  final VoidCallback? onPressed;
  final RoundedRectangleBorder groupShape;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final key = optionKey ?? ValueKey('activity-answer-$index');
    final background = selected
        ? colors.primaryContainer
        : colors.surfaceContainerLow;
    final foreground = selected ? colors.onPrimaryContainer : colors.onSurface;
    final shape = selected && !SadaLayout.stacksForLargeText(context)
        ? SadaShapes.pill
        : groupShape;
    final row = Row(
      spacing: Space.sm,
      children: [
        if (poll)
          if (pending)
            const SadaLoadingIndicator(strokeWidth: 2)
          else
            ExcludeSemantics(
              child: Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 20,
              ),
            )
        else
          ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: selected
                      ? colors.primary
                      : colors.surfaceContainerHighest,
                  shape: selected ? SadaShapes.pill : SadaShapes.small,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                    child: Text(
                      MaterialLocalizations.of(context)
                          .formatDecimal(index! + 1),
                      textAlign: TextAlign.center,
                      style: context.text.labelMedium?.copyWith(
                        color: selected
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Expanded(child: Text(text)),
        if (count case final votes?)
          Semantics(
            label: context.l.activityVoteCount(votes),
            excludeSemantics: true,
            child: Text(
              MaterialLocalizations.of(context).formatDecimal(votes),
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        if (!poll && pending)
          const SadaLoadingIndicator(strokeWidth: 2)
        else if (!poll && selected)
          const ExcludeSemantics(child: Icon(Icons.check, size: 20)),
      ],
    );
    final votes = count;
    final totalVotes = total;
    final share =
        votes != null &&
            totalVotes != null &&
            votes >= 0 &&
            totalVotes > 0 &&
            votes <= totalVotes
        ? votes / totalVotes
        : null;
    final content = share == null
        ? row
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.xs,
            children: [
              row,
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  key: const ValueKey('activity-vote-share'),
                  value: share,
                  minHeight: Space.xs,
                  borderRadius: BorderRadius.circular(Space.xs),
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                  backgroundColor: colors.surfaceContainerHighest,
                  stopIndicatorColor: Colors.transparent,
                  trackGap: 0,
                ),
              ),
            ],
          );
    // Results are readable content rather than disabled controls.
    if (results) {
      return Semantics(
        selected: selected,
        child: Material(
          key: key,
          color: background,
          shape: shape,
          child: Padding(
            padding: const EdgeInsets.all(Space.md),
            child: DefaultTextStyle.merge(
              style: context.text.bodyMedium!.copyWith(color: foreground),
              child: IconTheme.merge(
                data: IconThemeData(color: foreground),
                child: content,
              ),
            ),
          ),
        ),
      );
    }
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      final ink = onPressed == null && !selected
          ? colors.onSurfaceVariant
          : foreground;
      return Semantics(
        key: key,
        selected: selected,
        child: CupertinoButton(
          color: background,
          disabledColor: selected ? background : colors.surfaceContainerHigh,
          foregroundColor: ink,
          minimumSize: const Size.square(Space.xxxxl),
          borderRadius: selected && !SadaLayout.stacksForLargeText(context)
              ? BorderRadius.circular(SadaRadii.extraExtraLarge)
              : groupShape.borderRadius.resolve(Directionality.of(context)),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.sm,
          ),
          alignment: AlignmentDirectional.centerStart,
          onPressed: onPressed,
          child: DefaultTextStyle.merge(
            style: context.text.bodyMedium!.copyWith(color: ink),
            child: IconTheme.merge(
              data: IconThemeData(color: ink),
              child: content,
            ),
          ),
        ),
      );
    }
    return OutlinedButton(
      key: key,
      isSelected: selected,
      onPressed: onPressed,
      style:
          OutlinedButton.styleFrom(
            sizeVariant: ButtonSizeVariant.small,
            shapeVariant: ButtonShapeVariant.square,
            backgroundColor: background,
            disabledBackgroundColor: selected ? background : null,
            foregroundColor: foreground,
            disabledForegroundColor: selected ? foreground : null,
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
            ),
            alignment: AlignmentDirectional.centerStart,
            minimumSize: const Size.square(Space.xxxxl),
            visualDensity: VisualDensity.standard,
            tapTargetSize: MaterialTapTargetSize.padded,
            animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: Space.sm,
            ),
          ).copyWith(
            shape: SadaShapes.press(
              context,
              rest: shape,
              pressed: SadaShapes.medium,
            ),
          ),
      child: content,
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
                style: context.text.bodyMedium?.copyWith(color: foreground),
                semanticsLabel: correct
                    ? '$text, ${context.l.correctAnswer}'
                    : chosenWrong
                    ? '$text, ${context.l.incorrectAnswer}'
                    : text,
              ),
            ),
            if (correct || chosenWrong)
              ExcludeSemantics(
                child: Icon(
                  correct ? Icons.check : Icons.close,
                  color: foreground,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Native choice targets shared by live and preview activity rails.
/// The stage layout reserves space for every visible option.
class InlineRoomChoices extends StatelessWidget {
  const InlineRoomChoices({
    required this.options,
    required this.selectedIndex,
    required this.onVote,
    this.pendingIndex,
    this.counts = const [null, null],
    this.enabled = true,
    this.poll = true,
    this.results = false,
    super.key,
  });

  final List<String> options;
  final int? selectedIndex, pendingIndex;
  final List<int?> counts;
  final bool enabled, poll, results;
  final ValueChanged<int> onVote;

  static RoundedRectangleBorder shapeFor(int index, int count) => count <= 1
      ? SadaShapes.medium
      : index == 0
      ? SadaShapes.connectedTop
      : index == count - 1
      ? SadaShapes.connectedBottom
      : SadaShapes.small;

  static const reservedHeight = 144.0;

  static double heightFor(List<String> options) => options.length * 72.0;

  static bool fits(BuildContext context, double width, List<String> options) {
    if (width < 280 ||
        options.length < 2 ||
        options.length > 4 ||
        SadaLayout.stacksForLargeText(context)) {
      return false;
    }
    // Reserve icon, number, padding and the native button's state space.
    for (final option in options) {
      final painter = TextPainter(
        text: TextSpan(text: option, style: context.text.labelLarge),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 2,
      )..layout(maxWidth: width - 128);
      final fits = !painter.didExceedMaxLines && painter.height <= 40;
      painter.dispose();
      if (!fits) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final sum =
        counts.length == 2 &&
            counts.every((count) => count != null && count >= 0)
        ? counts[0]! + counts[1]!
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: Space.xs,
      children: [
        for (final (index, text) in options.indexed)
          if (!poll)
            ActivityAnswerOption(
              key: ValueKey('room-inline-game-option-$index'),
              index: index,
              groupShape: shapeFor(index, options.length),
              text: text,
              selected: selectedIndex == index,
              pending: pendingIndex == index,
              onPressed:
                  enabled && pendingIndex == null && selectedIndex != index
                  ? () => onVote(index)
                  : null,
            )
          else
            ActivityAnswerOption.poll(
              optionKey: ValueKey('room-inline-poll-option-$index'),
              groupShape: shapeFor(index, options.length),
              text: text,
              selected: selectedIndex == index,
              count: counts.length == 2 ? counts[index] : null,
              total: sum,
              pending: pendingIndex == index,
              results: results,
              onPressed:
                  enabled &&
                      !results &&
                      pendingIndex == null &&
                      selectedIndex != index
                  ? () => onVote(index)
                  : null,
            ),
      ],
    );
  }
}
