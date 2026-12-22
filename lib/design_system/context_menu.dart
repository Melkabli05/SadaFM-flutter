import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Visual contract shared by anchored menus and the message action overlay.
abstract final class SadaMenuAppearance {
  static const inset = Space.md;
  static const verticalPadding = Space.xs;
  static const rowHeight = Space.xxxxl;
  static const rowPadding = EdgeInsets.symmetric(horizontal: Space.md);
  static const dividerHeight = 1.0;
  static const elevation = 3.0;
  static const shape = SadaShapes.extraLarge;

  static double width(BuildContext context) =>
      (MediaQuery.sizeOf(context).width - 2 * inset).clamp(0.0, 272.0);

  static Color surface(BuildContext context) =>
      context.colors.surfaceContainerHigh;

  static Color shadow(BuildContext context) =>
      context.colors.shadow.withValues(alpha: .18);

  static ButtonStyle itemStyle(BuildContext context, {Color? color}) {
    final accent = color ?? context.colors.primary;
    final foreground = color ?? context.colors.onSurface;
    return MenuItemButton.styleFrom(
      minimumSize: const Size(0, rowHeight),
      padding: rowPadding,
      shape: SadaShapes.small,
      foregroundColor: foreground,
      iconColor: foreground,
      backgroundColor: Colors.transparent,
    ).copyWith(
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return accent.withValues(alpha: .14);
        }
        if (states.contains(WidgetState.focused)) {
          return accent.withValues(alpha: .12);
        }
        if (states.contains(WidgetState.hovered)) {
          return accent.withValues(alpha: .08);
        }
        return null;
      }),
    );
  }

  static const divider = Divider(
    height: dividerHeight,
    thickness: dividerHeight,
    indent: Space.md,
    endIndent: Space.md,
  );
}

class SadaMenuLabel extends StatelessWidget {
  const SadaMenuLabel({
    required this.icon,
    required this.label,
    this.color,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Space.sm,
    children: [
      ExcludeSemantics(child: Icon(icon, size: 20, color: color)),
      Expanded(
        child: Text(
          label,
          style: context.text.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ],
  );
}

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
    this.alignToStart = false,
    this.onOpen,
    this.onClose,
    this.triggerBuilder,
    super.key,
  });

  final List<SadaMenuAction> items;
  final IconData icon;
  final String? tooltip;
  final MenuController? controller;
  final bool enabled, alignToStart;
  final VoidCallback? onOpen, onClose;
  final Widget Function(BuildContext, FocusNode, VoidCallback?)? triggerBuilder;

  @override
  State<SadaContextMenu> createState() => _SadaContextMenuState();
}

class _SadaContextMenuState extends State<SadaContextMenu> {
  final _buttonFocus = FocusNode();
  final _localController = MenuController();
  LocalHistoryEntry? _menuHistory;

  MenuController get _controller => widget.controller ?? _localController;
  bool get _canOpen =>
      widget.enabled && widget.items.any((item) => item.onPressed != null);

  @override
  void didUpdateWidget(covariant SadaContextMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canOpen && _controller.isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_canOpen && _controller.isOpen) _controller.close();
      });
    }
  }

  void _opened() {
    // MenuAnchor is an overlay, not a route. Register it with the current
    // route so system Back closes this menu before leaving its screen.
    final route = ModalRoute.of(context);
    if (route != null && _menuHistory == null) {
      final entry = LocalHistoryEntry(
        impliesAppBarDismissal: false,
        onRemove: () {
          final wasOpen = _menuHistory != null;
          _menuHistory = null;
          if (wasOpen && mounted && _controller.isOpen) _controller.close();
        },
      );
      _menuHistory = entry;
      route.addLocalHistoryEntry(entry);
    }
    widget.onOpen?.call();
  }

  void _closed() {
    final entry = _menuHistory;
    _menuHistory = null;
    entry?.remove();
    widget.onClose?.call();
  }

  @override
  void dispose() {
    final entry = _menuHistory;
    _menuHistory = null;
    entry?.remove();
    _buttonFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = SadaMenuAppearance.width(context);
    final common = widget.items.where((item) => !item.destructive);
    final destructive = widget.items.where((item) => item.destructive);
    return MenuAnchor(
      controller: _controller,
      semanticLabel: widget.tooltip ?? context.l.moreActions,
      childFocusNode: _buttonFocus,
      useRootOverlay: true,
      crossAxisUnconstrained: false,
      alignmentOffset: Offset(widget.alignToStart ? 0 : -width, Space.xs),
      reservedPadding: const EdgeInsets.all(SadaMenuAppearance.inset),
      clipBehavior: Clip.antiAlias,
      consumeOutsideTap: true,
      onOpen: _opened,
      onClose: _closed,
      style: MenuStyle(
        alignment: widget.alignToStart
            ? AlignmentDirectional.bottomStart
            : AlignmentDirectional.bottomEnd,
        backgroundColor: WidgetStatePropertyAll(
          SadaMenuAppearance.surface(context),
        ),
        elevation: const WidgetStatePropertyAll(SadaMenuAppearance.elevation),
        shadowColor: WidgetStatePropertyAll(SadaMenuAppearance.shadow(context)),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: const WidgetStatePropertyAll(SadaMenuAppearance.shape),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: SadaMenuAppearance.verticalPadding),
        ),
        fixedSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      ),
      menuChildren: [
        for (final action in common)
          action._build(context, enabled: widget.enabled),
        if (common.isNotEmpty && destructive.isNotEmpty)
          SadaMenuAppearance.divider,
        for (final action in destructive)
          action._build(context, enabled: widget.enabled),
      ],
      builder: (context, controller, child) {
        final tooltip = widget.tooltip ?? context.l.moreActions;
        final VoidCallback? activate = !_canOpen
            ? null
            : () => controller.isOpen ? controller.close() : controller.open();
        if (widget.triggerBuilder case final build?) {
          return Semantics(
            expanded: controller.isOpen,
            child: build(context, _buttonFocus, activate),
          );
        }
        final foreground = controller.isOpen
            ? colors.primary
            : colors.onSurfaceVariant;
        final apple = switch (Theme.of(context).platform) {
          TargetPlatform.iOS || TargetPlatform.macOS => true,
          _ => false,
        };
        return Semantics(
          expanded: controller.isOpen,
          child: apple
              ? Tooltip(
                  message: tooltip,
                  child: CupertinoButton(
                    focusNode: _buttonFocus,
                    minimumSize: const Size.square(Space.xxxxl),
                    padding: EdgeInsets.zero,
                    foregroundColor: foreground,
                    onPressed: activate,
                    child: Icon(widget.icon),
                  ),
                )
              : IconButton(
                  focusNode: _buttonFocus,
                  tooltip: tooltip,
                  isSelected: controller.isOpen,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(Space.xxxxl),
                    foregroundColor: foreground,
                  ),
                  onPressed: activate,
                  icon: Icon(widget.icon),
                ),
        );
      },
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

  Widget _build(BuildContext context, {required bool enabled}) {
    final colors = context.colors;
    return MenuItemButton(
      onPressed: enabled ? onPressed : null,
      style: SadaMenuAppearance.itemStyle(
        context,
        color: destructive ? colors.error : null,
      ),
      child: SadaMenuLabel(icon: icon, label: label),
    );
  }
}
