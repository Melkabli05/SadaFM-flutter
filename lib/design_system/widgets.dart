import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDialogAction, CupertinoTabBar;
import 'package:flag/flag.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this)!;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;

  // Material's default tonal buttons use the secondary role. SadaFM reserves
  // that role for social accents, so actionable tonal controls use Ocean.
  ButtonStyle get tonalActionStyle => FilledButton.styleFrom(
    backgroundColor: colors.primaryContainer,
    foregroundColor: colors.onPrimaryContainer,
  );
}

/// Non-interactive state cue; the label remains visible without color or motion.
class SadaStatusCue extends StatelessWidget {
  const SadaStatusCue({
    required this.icon,
    required this.label,
    this.color,
    this.maxLines,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? context.colors.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 16, color: ink)),
        const SizedBox(width: Space.xs),
        Flexible(
          child: Text(
            label,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: context.text.labelMedium?.copyWith(color: ink),
          ),
        ),
      ],
    );
  }
}

/// Small, non-interactive event/feature mark; never replaces the event text.
class SadaAccentIcon extends StatelessWidget {
  const SadaAccentIcon({
    required this.icon,
    required this.accent,
    this.extent = 40,
    super.key,
  });

  final IconData icon;
  final SadaAccent accent;
  final double extent;

  @override
  Widget build(BuildContext context) {
    final tone = accent.colors(context.colors);
    final wash = accent.wash(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: extent,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: wash == null ? tone.container : null,
            gradient: wash,
            shape: SadaShapes.large,
          ),
          child: Icon(icon, size: extent * 0.5, color: tone.onContainer),
        ),
      ),
    );
  }
}

class PersonAvatar extends StatelessWidget {
  const PersonAvatar(
    this.name, {
    super.key,
    this.radius = 24,
    this.imageUrl,
    this.imageOrigin,
  });
  final String name;
  final double radius;
  final String? imageUrl;
  final Uri? imageOrigin;

  String? get _assetPath {
    final value = imageUrl;
    if (value == null || !value.startsWith('asset:')) return null;
    final path = value.substring('asset:'.length);
    return path.isEmpty ? null : path;
  }

  Uri? get resolvedImage {
    final value = imageUrl;
    if (value == null || value.isEmpty || value.startsWith('asset:')) {
      return null;
    }
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.hasScheme) return uri.scheme == 'https' ? uri : null;
    if (uri.hasAuthority || imageOrigin == null) return null;
    return imageOrigin!.resolveUri(uri);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tones = [
      (c.tertiaryContainer, c.onTertiaryContainer),
      (c.primaryContainer, c.onPrimaryContainer),
      (c.secondaryContainer, c.onSecondaryContainer),
    ];
    final (bg, fg) =
        tones[name.codeUnits.fold<int>(0, (sum, n) => sum + n) % tones.length];
    final initials = Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
    );
    final asset = _assetPath;
    final uri = resolvedImage;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        foregroundColor: fg,
        child: asset != null
            ? ClipOval(
                child: Image.asset(
                  asset,
                  width: radius * 2,
                  height: radius * 2,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Center(child: initials),
                ),
              )
            : uri == null
            ? initials
            : ClipOval(
                child: Image.network(
                  uri.toString(),
                  width: radius * 2,
                  height: radius * 2,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) =>
                      progress == null ? child : Center(child: initials),
                  errorBuilder: (context, error, stackTrace) =>
                      Center(child: initials),
                ),
              ),
      ),
    );
  }
}

/// A compact exclusive-filter strip; larger system text wraps naturally.
class SadaFilterRow extends StatelessWidget {
  const SadaFilterRow({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (SadaLayout.stacksForLargeText(context, at: 14)) {
      return Wrap(spacing: Space.sm, runSpacing: Space.xs, children: children);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(spacing: Space.sm, children: children),
    );
  }
}

/// Morphing M3 Expressive filter chip shared by People and Rooms screens.
class SadaExpressiveFilterChip extends StatelessWidget {
  const SadaExpressiveFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.flagCountryCode,
    super.key,
  });

  final String label;
  final String? flagCountryCode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final shape = selected ? SadaShapes.pill : SadaShapes.large;
    final flagCode = flagCountryCode;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: reduceMotion ? Duration.zero : SadaMotion.standard,
        curve: SadaMotion.spatialCurve,
        decoration: ShapeDecoration(
          color: selected
              ? colors.primaryContainer
              : colors.surfaceContainerLowest,
          shape: shape,
        ),
        child: Material(
          color: Colors.transparent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: shape,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Space.xxxxl),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.md,
                  vertical: Space.compact,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: Space.xs,
                  children: [
                    if (selected && flagCode == null)
                      Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: colors.onPrimaryContainer,
                      )
                    else if (flagCode != null)
                      Flag.fromString(
                        flagCode.toLowerCase(),
                        width: 15,
                        height: 11,
                        fit: BoxFit.fill,
                        borderRadius: 2,
                      ),
                    Flexible(
                      child: Text(
                        label,
                        style: context.text.labelLarge?.copyWith(
                          color: selected
                              ? colors.onPrimaryContainer
                              : colors.onSurfaceVariant,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.scrollController,
    this.topPadding = Space.md,
    this.bottomPadding = Space.xl,
  }) : itemCount = null,
       itemBuilder = null;

  const PageBody.builder({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.scrollController,
    this.topPadding = Space.md,
    this.bottomPadding = Space.xl,
  }) : children = const [];

  final List<Widget> children;
  final int? itemCount;
  final IndexedWidgetBuilder? itemBuilder;
  final ScrollController? scrollController;
  final double topPadding;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final horizontalPadding = SadaLayout.pageInset(bounds.maxWidth);
      final padding = EdgeInsets.fromLTRB(
        horizontalPadding,
        topPadding,
        horizontalPadding,
        bottomPadding,
      );
      if (itemBuilder case final builder?) {
        return ListView.builder(
          controller: scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: padding,
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: itemCount,
          itemBuilder: builder,
        );
      }
      return ListView(
        controller: scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: padding,
        children: children,
      );
    },
  );
}

class SadaBottomNavigationBar extends StatelessWidget {
  const SadaBottomNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.animationDuration,
  });

  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Duration? animationDuration;

  @override
  Widget build(BuildContext context) {
    final largeText = SadaLayout.stacksForLargeText(context);
    if (Theme.of(context).platform == TargetPlatform.iOS && !largeText) {
      return CupertinoTabBar(
        currentIndex: selectedIndex,
        onTap: onDestinationSelected,
        activeColor: context.colors.primary,
        inactiveColor: context.colors.onSurfaceVariant,
        items: [
          for (final destination in destinations)
            BottomNavigationBarItem(
              icon: destination.icon,
              activeIcon: destination.selectedIcon,
              label: destination.label,
              tooltip: destination.tooltip,
            ),
        ],
      );
    }

    return NavigationBar(
      selectedIndex: selectedIndex,
      labelBehavior: largeText
          ? NavigationDestinationLabelBehavior.onlyShowSelected
          : NavigationDestinationLabelBehavior.alwaysShow,
      animationDuration:
          animationDuration ??
          SadaMotion.duration(context, SadaMotion.standard),
      onDestinationSelected: onDestinationSelected,
      destinations: destinations,
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {this.subtitle, this.trailing, super.key});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.text.titleLarge),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: Space.sm), trailing!],
        ],
      ),
      if (subtitle != null) ...[
        const SizedBox(height: Space.xs),
        Text(subtitle!, style: context.text.bodyMedium),
      ],
    ],
  );
}

class DemoNote extends StatelessWidget {
  const DemoNote({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: Row(
      children: [
        Icon(
          Icons.science_outlined,
          size: 16,
          color: context.colors.onSurfaceVariant,
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(
            context.l.demo,
            style: context.text.labelSmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

class EmptyContent extends StatelessWidget {
  const EmptyContent({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });
  final IconData icon;
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: ShapeDecoration(
              color: context.colors.primaryContainer,
              shape: SadaShapes.expressiveSurface,
            ),
            child: Icon(
              icon,
              size: 32,
              color: context.colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: Space.lg),
          Text(
            text,
            textAlign: TextAlign.center,
            style: context.text.titleMedium,
          ),
          if (action != null) ...[const SizedBox(height: Space.md), action!],
        ],
      ),
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context,
  String title, {
  String? description,
  required String action,
  bool isDestructive = false,
  IconData? icon,
}) async =>
    await showAdaptiveDialog<bool>(
      context: context,
      builder: (c) {
        final platform = Theme.of(c).platform;
        final isCupertino =
            platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
        final cancel = isCupertino
            ? CupertinoDialogAction(
                onPressed: () => Navigator.pop(c, false),
                child: Text(c.l.cancel),
              )
            : TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(c.l.cancel),
              );
        final confirm = isCupertino
            ? CupertinoDialogAction(
                isDestructiveAction: isDestructive,
                onPressed: () => Navigator.pop(c, true),
                child: Text(action),
              )
            : FilledButton(
                style: isDestructive
                    ? FilledButton.styleFrom(
                        backgroundColor: c.colors.error,
                        foregroundColor: c.colors.onError,
                      )
                    : null,
                onPressed: () => Navigator.pop(c, true),
                child: Text(action),
              );

        return AlertDialog.adaptive(
          icon: icon == null ? null : Icon(icon),
          title: Text(title),
          content: description == null ? null : Text(description),
          actions: [cancel, confirm],
        );
      },
    ) ??
    false;
