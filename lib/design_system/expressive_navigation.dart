import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsRole;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The tab's semantic hint retains the count even when a numeric badge
/// would obscure its icon with enlarged system text.
Widget sadaNavigationBadge(
  BuildContext context,
  IconData icon,
  int count, {
  bool communication = false,
}) {
  final child = Icon(icon);
  if (count <= 0) return child;
  final backgroundColor = communication ? context.colors.primary : null;
  final textColor = communication ? context.colors.onPrimary : null;
  if (MediaQuery.textScalerOf(context).scale(12) >= 21) {
    return Badge(backgroundColor: backgroundColor, child: child);
  }
  return Badge.count(
    count: count,
    maxCount: 99,
    backgroundColor: backgroundColor,
    textColor: textColor,
    child: child,
  );
}

/// Presentation only. Branch selection and Create are owned by the app shell.
class SadaExpressiveNavigation extends StatelessWidget {
  const SadaExpressiveNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.createLabel,
    required this.onCreate,
    this.showCreate = true,
    this.capsuleTucked = false,
    this.onCapsuleFocusChanged,
    super.key,
  });

  final List<({String label, String? hint, Widget icon, Widget selectedIcon})>
  destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String createLabel;
  final VoidCallback? onCreate;
  final bool showCreate;
  final bool capsuleTucked;
  final ValueChanged<bool>? onCapsuleFocusChanged;

  static const createExtent = Space.xxxxl + Space.xs * 2;
  static const createShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.textField)),
  );

  double _maxLabelWidth(BuildContext context, TextStyle? style) {
    var maxWidth = 0.0;
    for (final destination in destinations) {
      final painter = TextPainter(
        text: TextSpan(text: destination.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.localeOf(context),
        maxLines: 1,
      )..layout();
      maxWidth = math.max(maxWidth, painter.width);
      painter.dispose();
    }
    return maxWidth.ceilToDouble();
  }

  double _labeledHeight(BuildContext context, double width, int columns) {
    var total = 0.0, rowHeight = 0.0;
    for (final (index, destination) in destinations.indexed) {
      final painter = TextPainter(
        text: TextSpan(text: destination.label, style: context.text.labelLarge),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.localeOf(context),
      )..layout(maxWidth: width / columns - Space.xs * 2 - 0.01);
      rowHeight = math.max(rowHeight, 24 + Space.xs * 3 + painter.height);
      painter.dispose();
      if ((index + 1) % columns == 0 || index == destinations.length - 1) {
        total += math.max(Space.xxxxl, rowHeight);
        rowHeight = 0;
      }
    }
    return total + (showCreate ? createExtent + Space.sm : 0) + Space.xs * 4;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTucked =
        capsuleTucked && !MediaQuery.accessibleNavigationOf(context);
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : effectiveTucked
        ? const Duration(milliseconds: 180)
        : const Duration(milliseconds: 280);
    final animCurve = effectiveTucked
        ? Curves.easeInCubic
        : SadaMotion.spatialCurve;

    Widget wrapCapsule(Widget child) => Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: onCapsuleFocusChanged,
      child: IgnorePointer(
        ignoring: effectiveTucked,
        child: ExcludeSemantics(
          excluding: effectiveTucked,
          child: AnimatedSlide(
            offset: effectiveTucked ? const Offset(0, 0.35) : Offset.zero,
            duration: animDuration,
            curve: animCurve,
            child: AnimatedOpacity(
              opacity: effectiveTucked ? 0 : 1,
              duration: reduceMotion
                  ? Duration.zero
                  : Duration(milliseconds: effectiveTucked ? 140 : 200),
              curve: animCurve,
              child: child,
            ),
          ),
        ),
      ),
    );

    final create = SizedBox.square(
      dimension: createExtent,
      child: IconButton.filled(
        key: const ValueKey('sada-nav-create'),
        tooltip: createLabel,
        onPressed: onCreate,
        icon: const Icon(Icons.add, size: 28),
        style: IconButton.styleFrom(
          shape: createShape,
          backgroundColor: context.colors.primary,
          foregroundColor: context.colors.onPrimary,
        ),
      ),
    );
    final labelStyle = context.text.labelLarge;
    final extra = _maxLabelWidth(context, labelStyle) + Space.xs * 2;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.sm,
          Space.xs,
          Space.sm,
          Space.sm,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final fullWidth = bounds.maxWidth - Space.xs * 2;
                final inlineWidth =
                    fullWidth - (showCreate ? createExtent + Space.xs * 2 : 0);
                final inline =
                    (inlineWidth - extra) / destinations.length >=
                    Space.xxxxl + 0.01;
                final usable = inline ? inlineWidth : fullWidth;
                final base = (usable - extra) / destinations.length;
                final fallback =
                    base < Space.xxxxl + 0.01 ||
                    SadaLayout.stacksForLargeText(context, at: 14);
                if (fallback) {
                  final available = bounds.maxWidth - Space.xs * 2;
                  final columns = available / destinations.length >= extra
                      ? destinations.length
                      : 2;
                  // On a short phone the fully labeled grid can cover more
                  // than half the page. Keep every tab and the active label,
                  // rather than reducing system text or hiding destinations.
                  final viewport = MediaQuery.sizeOf(context).height;
                  if (available >= destinations.length * Space.xxxxl &&
                      _labeledHeight(context, available, columns) >
                          viewport * .4) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: ExcludeSemantics(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Space.sm,
                                  ),
                                  child: Text(
                                    destinations[selectedIndex].label,
                                    style: labelStyle?.copyWith(
                                      color: context.colors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (showCreate) create,
                          ],
                        ),
                        const SizedBox(height: Space.xs),
                        wrapCapsule(
                          Material(
                            color: context.colors.surfaceContainer,
                            shape: SadaShapes.pill,
                            child: Padding(
                              padding: const EdgeInsets.all(Space.xs),
                              child: _tabBar(
                                Row(
                                  key: const ValueKey('sada-nav-short'),
                                  children: [
                                    for (var i = 0; i < destinations.length; i++)
                                      Expanded(
                                        child: _destination(context, i),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      wrapCapsule(
                        Material(
                          color: context.colors.surfaceContainer,
                          shape: SadaShapes.surface,
                          child: Padding(
                            padding: const EdgeInsets.all(Space.xs),
                            child: _tabBar(
                              Wrap(
                                key: const ValueKey('sada-nav-labeled'),
                                children: [
                                  for (var i = 0; i < destinations.length; i++)
                                    SizedBox(
                                      width: available / columns - 0.01,
                                      child: _destination(
                                        context,
                                        i,
                                        labeled: true,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (showCreate) ...[
                        const SizedBox(height: Space.xs),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: create,
                        ),
                      ],
                    ],
                  );
                }
                final capsule = Material(
                  key: const ValueKey('sada-nav-capsule'),
                  color: context.colors.surfaceContainer,
                  shape: SadaShapes.pill,
                  child: Padding(
                    padding: const EdgeInsets.all(Space.xs),
                    child: _tabBar(
                      Row(
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            TweenAnimationBuilder<double>(
                              key: ValueKey('sada-nav-motion-$i'),
                              duration: SadaMotion.duration(
                                context,
                                SadaMotion.emphasized,
                              ),
                              curve: SadaMotion.spatialCurve,
                              tween: Tween(
                                begin: i == selectedIndex ? 1.0 : 0.0,
                                end: i == selectedIndex ? 1.0 : 0.0,
                              ),
                              builder: (context, progress, _) => SizedBox(
                                width: base + extra * progress - 0.01,
                                child: _destination(
                                  context,
                                  i,
                                  labelWidth: extra,
                                  labelProgress: progress,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
                if (!showCreate) return wrapCapsule(capsule);
                if (!inline) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      wrapCapsule(capsule),
                      if (showCreate) ...[
                        const SizedBox(height: Space.xs),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: create,
                        ),
                      ],
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: wrapCapsule(capsule)),
                    const SizedBox(width: Space.xs * 2),
                    create,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBar(Widget child) => Semantics(
    role: SemanticsRole.tabBar,
    container: true,
    explicitChildNodes: true,
    child: child,
  );

  Widget _destination(
    BuildContext context,
    int index, {
    bool labeled = false,
    double labelProgress = 0,
    double labelWidth = 0,
  }) {
    final destination = destinations[index];
    final selected = index == selectedIndex;
    final foreground = selected
        ? context.colors.onPrimaryContainer
        : context.colors.onSurfaceVariant;
    final icon = IconTheme.merge(
      data: IconThemeData(size: 24, color: foreground),
      child: selected ? destination.selectedIcon : destination.icon,
    );
    final label = Text(
      destination.label,
      style: context.text.labelLarge?.copyWith(color: foreground),
      textAlign: TextAlign.center,
    );
    return Semantics(
      key: ValueKey('sada-nav-destination-$index'),
      role: SemanticsRole.tab,
      selected: selected,
      label: destination.label,
      hint: destination.hint,
      onTap: () => onSelect(index),
      child: ExcludeSemantics(
        child: Tooltip(
          message: destination.label,
          child: Material(
            animationDuration: SadaMotion.duration(
              context,
              SadaMotion.standard,
            ),
            shape: SadaShapes.pill,
            color: selected
                ? context.colors.primaryContainer
                : Colors.transparent,
            child: InkWell(
              customBorder: SadaShapes.pill,
              onTap: () => onSelect(index),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Space.xxxxl),
                child: labeled
                    ? Padding(
                        padding: const EdgeInsets.all(Space.xs),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            icon,
                            const SizedBox(height: Space.xs),
                            label,
                          ],
                        ),
                      )
                    : SizedBox(
                        height: Space.xxxxl,
                        child: Row(
                          children: [
                            Expanded(child: Center(child: icon)),
                            if (labelProgress > 0)
                              SizedBox(
                                width: labelWidth * labelProgress,
                                child: ClipRect(
                                  child: OverflowBox(
                                    alignment: AlignmentDirectional.centerStart,
                                    minWidth: labelWidth,
                                    maxWidth: labelWidth,
                                    child: Opacity(
                                      opacity: labelProgress
                                          .clamp(0, 1)
                                          .toDouble(),
                                      child: Align(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: label,
                                      ),
                                    ),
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
      ),
    );
  }
}
