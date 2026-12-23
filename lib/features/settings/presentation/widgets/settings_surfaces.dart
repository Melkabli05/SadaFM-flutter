import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Tonal sections share one shape, inset and optional semantic heading.
class SettingsSurface extends StatelessWidget {
  const SettingsSurface({
    required this.children,
    this.title,
    this.icon,
    this.accent,
    super.key,
  });

  final List<Widget> children;
  final String? title;
  final IconData? icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    semanticContainer: false,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.surface,
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.xxs,
        children: [
          if (title case final label?)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.xs,
                Space.xs,
                Space.xs,
                Space.sm,
              ),
              child: Row(
                spacing: Space.xs,
                children: [
                  if (icon case final glyph?)
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: (accent ?? context.colors.primary).withValues(
                          alpha: 0.10,
                        ),
                        shape: SadaShapes.expressiveSurface,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(Space.xs),
                        child: Icon(glyph, size: 18, color: accent),
                      ),
                    ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        label,
                        style: context.text.titleSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ...children,
        ],
      ),
    ),
  );
}

/// Keep native switching/semantics and animate only the confirmed state.
class SettingsToggle extends StatelessWidget {
  const SettingsToggle({
    required this.title,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.highlightSelection = true,
    super.key,
  });

  final String title;
  final IconData icon;
  final bool value;
  final bool highlightSelection;
  final ValueChanged<bool>? onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    // A save in flight disables the control but does not erase its state.
    // Notification preferences use the switch itself as their state indicator;
    // they don't turn an entire group of enabled rows into selected cards.
    final highlighted = highlightSelection && value;
    final tile = SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
      minTileHeight: Space.xxxxl,
      minLeadingWidth: Space.lg,
      horizontalTitleGap: Space.sm,
      secondary: Icon(
        icon,
        size: 20,
        color: highlighted
            ? context.colors.onPrimaryContainer
            : context.colors.onSurfaceVariant,
      ),
      title: Text(
        title,
        style: highlighted
            ? const TextStyle(fontWeight: FontWeight.w600)
            : null,
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: !highlightSelection && onChanged == null
                  ? context.text.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    )
                  : null,
            ),
      value: value,
      thumbIcon: highlightSelection
          ? null
          : WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? const Icon(Icons.check, size: 16)
                  : null,
            ),
      onChanged: onChanged,
    );
    return highlightSelection
        ? SettingsSelection(selected: value, child: tile)
        : tile;
  }
}

class SettingsSelection extends StatelessWidget {
  const SettingsSelection({
    required this.selected,
    required this.child,
    super.key,
  });

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: SadaMotion.duration(context, SadaMotion.fast),
    curve: SadaMotion.effectsCurve,
    decoration: ShapeDecoration(
      color: selected ? context.colors.primaryContainer : Colors.transparent,
      shape: selected ? SadaShapes.extraLarge : SadaShapes.small,
    ),
    child: Material(
      type: MaterialType.transparency,
      shape: SadaShapes.extraLarge,
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );
}

class SettingsDestinationTile extends StatelessWidget {
  const SettingsDestinationTile({
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.trailing = Icons.chevron_right,
    this.destructive = false,
    super.key,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onTap;
  final String? subtitle;
  final IconData? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: Space.xxxxl,
    minLeadingWidth: Space.lg,
    horizontalTitleGap: Space.sm,
    contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
    leading: destructive
        ? DecoratedBox(
            decoration: ShapeDecoration(
              color: context.colors.errorContainer,
              shape: SadaShapes.expressiveSurface,
            ),
            child: Padding(
              padding: const EdgeInsets.all(Space.xs),
              child: Icon(
                icon,
                size: 20,
                color: context.colors.onErrorContainer,
              ),
            ),
          )
        : Icon(icon, size: 20),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: trailing == null ? null : Icon(trailing!, size: 20),
    shape: SadaShapes.large,
    iconColor: destructive ? context.colors.error : context.colors.primary,
    textColor: destructive ? context.colors.error : null,
    onTap: onTap,
  );
}
