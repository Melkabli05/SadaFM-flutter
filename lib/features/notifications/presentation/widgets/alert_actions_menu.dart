import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Shared overflow treatment for individual alerts and inbox actions.
class AlertActionsMenu extends StatefulWidget {
  const AlertActionsMenu({
    required this.items,
    required this.icon,
    this.enabled = true,
    this.onOpen,
    this.onClose,
    super.key,
  });

  final List<Widget> items;
  final IconData icon;
  final bool enabled;
  final VoidCallback? onOpen, onClose;

  @override
  State<AlertActionsMenu> createState() => _AlertActionsMenuState();
}

class _AlertActionsMenuState extends State<AlertActionsMenu> {
  final _buttonFocus = FocusNode();

  @override
  void dispose() {
    _buttonFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = (MediaQuery.sizeOf(context).width - Space.xl).clamp(
      0.0,
      240.0,
    );
    return MenuAnchor(
      childFocusNode: _buttonFocus,
      useRootOverlay: true,
      crossAxisUnconstrained: false,
      animated: !SadaMotion.shouldReduceMotion(context),
      alignmentOffset: Offset(-width, Space.xs),
      reservedPadding: const EdgeInsets.all(Space.md),
      clipBehavior: Clip.antiAlias,
      consumeOutsideTap: true,
      onOpen: widget.onOpen,
      onClose: widget.onClose,
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomEnd,
        backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHigh),
        elevation: const WidgetStatePropertyAll(3),
        shape: const WidgetStatePropertyAll(SadaShapes.extraLarge),
        side: WidgetStatePropertyAll(BorderSide(color: colors.outlineVariant)),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(Space.xs)),
        fixedSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      ),
      menuChildren: widget.items,
      builder: (context, controller, child) => IconButton(
        focusNode: _buttonFocus,
        tooltip: context.l.moreActions,
        isSelected: controller.isOpen,
        style: IconButton.styleFrom(minimumSize: const Size.square(Space.xxxxl))
            .copyWith(
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? colors.primaryContainer
                    : null,
              ),
            ),
        onPressed: !widget.enabled
            ? null
            : () => controller.isOpen ? controller.close() : controller.open(),
        icon: Icon(widget.icon),
      ),
    );
  }
}

Widget alertMenuAction(
  BuildContext context, {
  required String label,
  required IconData icon,
  required VoidCallback? onPressed,
  bool destructive = false,
}) {
  final colors = context.colors;
  return MenuItemButton(
    onPressed: onPressed,
    style: MenuItemButton.styleFrom(
      minimumSize: const Size(0, Space.xxxxl),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.sm,
      ),
      shape: SadaShapes.large,
      foregroundColor: destructive ? colors.onErrorContainer : colors.onSurface,
      backgroundColor: destructive ? colors.errorContainer : Colors.transparent,
    ),
    leadingIcon: ExcludeSemantics(child: Icon(icon)),
    child: Text(label),
  );
}
