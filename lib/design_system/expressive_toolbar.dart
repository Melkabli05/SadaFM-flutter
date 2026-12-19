import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

/// A floating Material action surface, not a navigation destination selector.
/// The caller owns all state, semantics and action callbacks.
class SadaExpressiveToolbar extends StatelessWidget {
  const SadaExpressiveToolbar({
    required this.primary,
    required this.actions,
    required this.trailingAction,
    this.compact = false,
    this.fillWidth = true,
    super.key,
  });

  static const primaryExtent = Space.xxxxl + Space.sm;
  static const actionExtent = Space.xxxxl;

  final Widget primary;
  final List<Widget> actions;
  final Widget trailingAction;
  final bool compact;
  final bool fillWidth;

  @override
  Widget build(BuildContext context) {
    final capsule = Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      shape: SadaShapes.pill,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Space.xs,
          vertical: compact ? 0 : Space.xs,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox.square(dimension: primaryExtent, child: primary),
            for (final action in actions)
              SizedBox.square(dimension: actionExtent, child: action),
          ],
        ),
      ),
    );
    final exit = SizedBox.square(
      dimension: primaryExtent,
      child: trailingAction,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 384),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final minimumWidth =
                primaryExtent * 2 +
                actionExtent * actions.length +
                Space.sm +
                2 * Space.xs;
            if (bounds.maxWidth < minimumWidth) {
              return Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Space.sm,
                runSpacing: Space.xs,
                children: [capsule, exit],
              );
            }
            return Row(
              mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (fillWidth) Expanded(child: capsule) else capsule,
                const SizedBox(width: Space.sm),
                exit,
              ],
            );
          },
        ),
      ),
    );
  }
}
