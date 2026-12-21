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
    this.pinPrimaryRight = false,
    super.key,
  });

  static const primaryExtent = Space.xxxxl + Space.sm;
  static const actionExtent = Space.xxxxl;

  final Widget primary;
  final List<Widget> actions;
  final Widget trailingAction;
  final bool compact;
  final bool fillWidth;
  final bool pinPrimaryRight;

  @override
  Widget build(BuildContext context) {
    final primaryControl = SizedBox.square(
      dimension: primaryExtent,
      child: primary,
    );
    final actionControls = [
      for (final action in actions)
        SizedBox.square(dimension: actionExtent, child: action),
    ];
    final capsule = Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      shape: SadaShapes.pill,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Space.xs,
          vertical: compact ? 0 : Space.xs,
        ),
        child: pinPrimaryRight
            ? Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  Flexible(
                    fit: fillWidth ? FlexFit.tight : FlexFit.loose,
                    child: Wrap(
                      textDirection: TextDirection.ltr,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: actionControls,
                    ),
                  ),
                  primaryControl,
                ],
              )
            : Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [primaryControl, ...actionControls],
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
                textDirection: pinPrimaryRight ? TextDirection.ltr : null,
                children: pinPrimaryRight ? [exit, capsule] : [capsule, exit],
              );
            }
            return Row(
              mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
              textDirection: pinPrimaryRight ? TextDirection.ltr : null,
              children: [
                if (pinPrimaryRight) ...[exit, const SizedBox(width: Space.sm)],
                if (fillWidth) Expanded(child: capsule) else capsule,
                if (!pinPrimaryRight) ...[
                  const SizedBox(width: Space.sm),
                  exit,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
