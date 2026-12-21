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
  Widget build(BuildContext context) => Material(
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
                    Icon(glyph, size: 20, color: accent),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        label,
                        style: context.text.titleSmall?.copyWith(color: accent),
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
    super.key,
  });

  final String title;
  final IconData icon;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => SettingsSelection(
    selected: value && onChanged != null,
    child: SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
      minTileHeight: Space.xxxxl,
      minLeadingWidth: Space.lg,
      horizontalTitleGap: Space.sm,
      secondary: Icon(
        icon,
        size: 20,
        color: onChanged == null
            ? context.colors.onSurfaceVariant
            : value
            ? context.colors.onPrimaryContainer
            : context.colors.onSurfaceVariant,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
    ),
  );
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
      shape: selected ? SadaShapes.large : SadaShapes.small,
    ),
    child: Material(
      type: MaterialType.transparency,
      shape: SadaShapes.large,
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
    leading: Icon(icon, size: 20),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: trailing == null ? null : Icon(trailing!, size: 20),
    shape: SadaShapes.large,
    iconColor: destructive ? context.colors.error : context.colors.primary,
    textColor: destructive ? context.colors.error : null,
    onTap: onTap,
  );
}
