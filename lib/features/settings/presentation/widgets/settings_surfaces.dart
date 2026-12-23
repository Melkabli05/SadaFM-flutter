import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoNavigationBar;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Keep the same Settings route and data while respecting platform navigation.
PreferredSizeWidget settingsAppBar(
  BuildContext context, {
  required String title,
  PreferredSizeWidget? bottom,
}) {
  final scaler = MediaQuery.textScalerOf(context);
  final large = SadaLayout.stacksForLargeText(context, at: 17);
  if (!kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
    final textStyle = context.text.titleMedium!.copyWith(fontSize: 17);
    final painter = TextPainter(
      text: TextSpan(text: title, style: textStyle),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout(maxWidth: MediaQuery.sizeOf(context).width - 2 * Space.md);
    final extraHeight = large ? painter.height + Space.sm : 0.0;
    painter.dispose();
    return CupertinoNavigationBar(
      automaticallyImplyLeading: false,
      automaticallyImplyMiddle: false,
      transitionBetweenRoutes: false,
      enableBackgroundFilterBlur: false,
      automaticBackgroundVisibility: false,
      backgroundColor: context.colors.surface,
      brightness: Theme.of(context).brightness,
      border: null,
      leading: Navigator.of(context).canPop()
          ? Semantics(
              label: MaterialLocalizations.of(context).backButtonTooltip,
              child: CupertinoButton(
                minimumSize: const Size.square(48),
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.of(context).maybePop(),
                child: IconTheme(
                  data: IconThemeData(color: context.colors.primary),
                  child: const BackButtonIcon(),
                ),
              ),
            )
          : null,
      middle: large
          ? null
          : Text(
              title,
              style: textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      bottom: large || bottom != null
          ? PreferredSize(
              preferredSize: Size.fromHeight(
                extraHeight + (bottom?.preferredSize.height ?? 0),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (large)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.md),
                      child: MediaQuery(
                        data: MediaQuery.of(context)
                            .copyWith(textScaler: scaler),
                        child: Semantics(
                          header: true,
                          child: Text(title, style: textStyle),
                        ),
                      ),
                    ),
                  if (large) const SizedBox(height: Space.sm),
                  ?bottom,
                ],
              ),
            )
          : null,
    );
  }
  return AppBar(title: Text(title), bottom: bottom);
}

ChipAnimationStyle? settingsChipMotion(BuildContext context) =>
    SadaMotion.shouldReduceMotion(context)
    ? ChipAnimationStyle(
        enableAnimation: AnimationStyle.noAnimation,
        selectAnimation: AnimationStyle.noAnimation,
        avatarDrawerAnimation: AnimationStyle.noAnimation,
      )
    : null;

/// Tonal sections share one shape, inset and optional semantic heading.
class SettingsSurface extends StatelessWidget {
  const SettingsSurface({
    required this.children,
    this.title,
    this.icon,
    this.accent = SadaAccent.ocean,
    super.key,
  });

  final List<Widget> children;
  final String? title;
  final IconData? icon;
  final SadaAccent accent;

  @override
  Widget build(BuildContext context) {
    final tone = accent.colors(context.colors);
    return Card.filled(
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
                          color: tone.container,
                          shape: SadaShapes.expressiveSurface,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(Space.xs),
                          child: Icon(glyph, size: 18, color: tone.onContainer),
                        ),
                      ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          label,
                          style: context.text.titleSmall?.copyWith(
                            color: tone.ink,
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
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
    minTileHeight: Space.xxxxl,
    minLeadingWidth: Space.lg,
    horizontalTitleGap: Space.sm,
    secondary: ExcludeSemantics(
      child: Icon(icon, size: 20, color: context.colors.onSurfaceVariant),
    ),
    title: Text(title),
    subtitle: subtitle == null
        ? null
        : Text(
            subtitle!,
            style: onChanged == null
                ? context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  )
                : null,
          ),
    value: value,
    // Material uses a visible on-thumb check; the Cupertino switch keeps its
    // platform appearance. The confirmed switch alone expresses the state.
    thumbIcon: !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS
        ? null
        : WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? const Icon(Icons.check, size: 16)
                : null,
          ),
    onChanged: onChanged,
  );
}

class SettingsSelection extends StatelessWidget {
  const SettingsSelection({
    required this.selected,
    required this.child,
    this.accent = SadaAccent.ocean,
    super.key,
  });

  final SadaAccent accent;
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: SadaMotion.duration(context, SadaMotion.fast),
    curve: SadaMotion.effectsCurve,
    decoration: ShapeDecoration(
      color: selected
          ? accent.colors(context.colors).container
          : Colors.transparent,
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
    trailing: trailing == null
        ? null
        : ExcludeSemantics(child: Icon(trailing!, size: 20)),
    shape: SadaShapes.large,
    iconColor: destructive ? context.colors.error : context.colors.primary,
    textColor: destructive ? context.colors.error : null,
    onTap: onTap,
  );
}
