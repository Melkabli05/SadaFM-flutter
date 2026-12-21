import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Anchored overflow for a short, contextual set of actions.
///
/// Screens supply localized labels and callbacks, and own any confirmation.
class SadaContextMenu extends StatefulWidget {
  const SadaContextMenu({
    required this.items,
    this.icon = Icons.more_horiz,
    this.tooltip,
    this.controller,
    this.enabled = true,
    this.onOpen,
    this.onClose,
    super.key,
  });

  final List<SadaMenuAction> items;
  final IconData icon;
  final String? tooltip;
  final MenuController? controller;
  final bool enabled;
  final VoidCallback? onOpen, onClose;

  @override
  State<SadaContextMenu> createState() => _SadaContextMenuState();
}

class _SadaContextMenuState extends State<SadaContextMenu> {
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
    final common = widget.items.where((item) => !item.destructive);
    final destructive = widget.items.where((item) => item.destructive);
    return MenuAnchor(
      controller: widget.controller,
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
        elevation: const WidgetStatePropertyAll(2),
        shape: const WidgetStatePropertyAll(SadaShapes.extraLarge),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: Space.xs),
        ),
        fixedSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      ),
      menuChildren: [
        for (final action in common) action._build(context),
        if (common.isNotEmpty && destructive.isNotEmpty)
          Divider(
            height: Space.xxs,
            thickness: 1,
            indent: Space.md,
            endIndent: Space.md,
            color: colors.outlineVariant,
          ),
        for (final action in destructive) action._build(context),
      ],
      builder: (context, controller, child) => IconButton(
        focusNode: _buttonFocus,
        tooltip: widget.tooltip ?? context.l.moreActions,
        isSelected: controller.isOpen,
        style: IconButton.styleFrom(minimumSize: const Size.square(Space.xxxxl))
            .copyWith(
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? colors.primary
                    : colors.onSurfaceVariant,
              ),
            ),
        onPressed: !widget.enabled || widget.items.isEmpty
            ? null
            : () => controller.isOpen ? controller.close() : controller.open(),
        icon: Icon(widget.icon),
      ),
    );
  }
}

class SadaMenuAction {
  const SadaMenuAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool destructive;

  Widget _build(BuildContext context) {
    final colors = context.colors;
    return MenuItemButton(
      onPressed: onPressed,
      style: MenuItemButton.styleFrom(
        minimumSize: const Size(0, Space.xxxxl),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.sm,
        ),
        shape: SadaShapes.small,
        foregroundColor: destructive ? colors.error : colors.onSurface,
        iconColor: destructive ? colors.error : colors.onSurface,
        backgroundColor: Colors.transparent,
      ),
      leadingIcon: ExcludeSemantics(child: Icon(icon)),
      child: Text(label),
    );
  }
}
