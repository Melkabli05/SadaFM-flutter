import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// A two-option switch for related views. Its pill never changes hit targets.
class ViewPillSwitch extends StatelessWidget {
  const ViewPillSwitch({
    required this.first,
    required this.second,
    required this.secondSelected,
    required this.onSelect,
    required this.keyPrefix,
    super.key,
  });

  final String first, second, keyPrefix;
  final bool secondSelected;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedIndex = secondSelected ? 1 : 0;
    final options = [first, second];

    Widget item(int index, {required bool stacked}) {
      final selected = index == selectedIndex;
      return Semantics(
        selected: selected,
        child: TextButton(
          key: ValueKey('$keyPrefix-$index'),
          onPressed: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            onSelect(index == 1);
          },
          style: TextButton.styleFrom(
            textStyle: context.text.labelLarge?.copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
            foregroundColor: selected
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
            backgroundColor: stacked && selected
                ? colors.primaryContainer
                : Colors.transparent,
            minimumSize: const Size(Space.xxxxl, Space.xxxxl),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.sm,
              vertical: Space.xs,
            ),
            shape: SadaShapes.pill,
          ),
          child: Text(options[index], textAlign: TextAlign.center),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, bounds) {
        final available = (bounds.maxWidth - 2 * Space.xxs) / options.length;
        final stacked =
            available < Space.xxxxl ||
            options.any((option) {
              final painter = TextPainter(
                text: TextSpan(
                  text: option,
                  style: context.text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout();
              final fits = painter.width + 2 * Space.sm <= available;
              painter.dispose();
              return !fits;
            });
        return Material(
          color: colors.surfaceContainer,
          shape: stacked ? SadaShapes.large : SadaShapes.pill,
          child: Padding(
            padding: const EdgeInsets.all(Space.xxs),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < options.length; index++)
                        item(index, stacked: true),
                    ],
                  )
                : Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedAlign(
                          key: ValueKey('$keyPrefix-indicator'),
                          alignment: secondSelected
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                          duration: SadaMotion.duration(
                            context,
                            SadaMotion.standard,
                          ),
                          curve: SadaMotion.spatialCurve,
                          child: FractionallySizedBox(
                            widthFactor: 0.5,
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: colors.primaryContainer,
                                shape: SadaShapes.pill,
                              ),
                            ),
                          ),
                        ),
                      ),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var index = 0; index < options.length; index++)
                              Expanded(child: item(index, stacked: false)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
