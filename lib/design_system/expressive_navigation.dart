import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter/services.dart' show HapticFeedback;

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
  final isDot = MediaQuery.textScalerOf(context).scale(12) >= 21;
  final badge = isDot
      ? Badge(backgroundColor: backgroundColor, child: child)
      : Badge.count(
          count: count,
          maxCount: 99,
          backgroundColor: backgroundColor,
          textColor: textColor,
          child: child,
        );
  // One-shot entrance when a badge appears (0 -> >0); count updates stay quiet.
  return _OneShotBadgeEntrance(
    key: ValueKey('nav-badge-${icon.codePoint}-$communication'),
    child: badge,
  );
}

class _OneShotBadgeEntrance extends StatefulWidget {
  const _OneShotBadgeEntrance({required this.child, super.key});
  final Widget child;

  @override
  State<_OneShotBadgeEntrance> createState() => _OneShotBadgeEntranceState();
}

class _OneShotBadgeEntranceState extends State<_OneShotBadgeEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SadaMotion.standard,
  );
  late final Animation<double> _curved = CurvedAnimation(
    parent: _controller,
    curve: SadaMotion.spatialCurve,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (SadaMotion.shouldReduceMotion(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (SadaMotion.shouldReduceMotion(context)) return widget.child;
    return FadeTransition(
      opacity: _curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.72, end: 1.0).animate(_curved),
        child: widget.child,
      ),
    );
  }
}

/// Presentation only. Branch selection and Create are owned by the app shell.
class SadaExpressiveNavigation extends StatefulWidget {
  const SadaExpressiveNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.createLabel,
    required this.onCreate,
    this.showCreate = true,
    this.capsuleTucked = false,
    this.enableScrub = true,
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
  final bool enableScrub;
  final ValueChanged<bool>? onCapsuleFocusChanged;

  static const createExtent = Space.xxxxl + Space.xs * 2;
  static const createShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.textField)),
  );
  static ButtonStyle createButtonStyle(BuildContext context) {
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    return IconButton.styleFrom(
      fixedSize: const Size.square(createExtent),
      backgroundColor: context.colors.primary,
      foregroundColor: context.colors.onPrimary,
      animationDuration: reduceMotion ? Duration.zero : SadaMotion.fast,
    ).copyWith(
      shape: WidgetStateProperty.resolveWith(
        (states) => !reduceMotion && states.contains(WidgetState.pressed)
            ? SadaShapes.large
            : createShape,
      ),
    );
  }

  static const _pressDuration = Duration(milliseconds: 80);
  static const _selectionDuration = Duration(milliseconds: 220);
  static const _minCommitDrag = 12.0;

  @override
  State<SadaExpressiveNavigation> createState() =>
      _SadaExpressiveNavigationState();
}

class _SadaExpressiveNavigationState extends State<SadaExpressiveNavigation>
    with SingleTickerProviderStateMixin {
  static const _flickVelocity = 300.0;

  final _capsuleKey = GlobalKey();
  final _tabKeys = <int, GlobalKey>{};
  late final _glide = AnimationController(vsync: this, value: 1);
  final _dragPosition = ValueNotifier<double?>(null);
  late int _toIndex = selectedIndex;
  late bool _toCreate = showCreate;
  late double _fromPill = _toIndex.toDouble();
  late double _fromCreate = _toCreate ? 1 : 0;
  late List<double> _fromLabels = List.generate(
    destinations.length,
    (i) => i == _toIndex ? 1 : 0,
  );

  int? _previewIndex;
  var _dragOrigin = Offset.zero;
  var _dragDx = 0.0;
  var _pillAtTouch = 0.0;
  var _dragging = false;
  int? _releasedIndex;

  double get _direction =>
      Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  double _blend(double from, double to) => from + (to - from) * _glide.value;
  double _labelAt(int i) => _blend(_fromLabels[i], i == _toIndex ? 1 : 0);
  double get _pillPosition =>
      _dragPosition.value ?? _blend(_fromPill, _toIndex.toDouble());
  double get _createFraction => _blend(_fromCreate, _toCreate ? 1 : 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (SadaMotion.shouldReduceMotion(context)) {
      _dragPosition.value = null;
      _glide.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant SadaExpressiveNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != selectedIndex ||
        oldWidget.showCreate != showCreate) {
      _releasedIndex = null;
      _dragging = false;
      _previewIndex = null;
      _settle();
    } else if (oldWidget.capsuleTucked != capsuleTucked && _dragging) {
      _dragging = false;
      _previewIndex = null;
      _settle();
    }
  }

  void _settle() {
    // Snapshot what's actually on screen. A new tap or a cancelled drag
    // resumes from that frame, never from a previous animation's endpoint.
    _fromPill = _pillPosition;
    _fromCreate = _createFraction;
    _fromLabels = List.generate(destinations.length, _labelAt);
    _toIndex = selectedIndex;
    _toCreate = showCreate;
    _dragPosition.value = null;
    final duration = SadaMotion.duration(
      context,
      SadaExpressiveNavigation._selectionDuration,
    );
    if (duration == Duration.zero) {
      _glide.value = 1;
      return;
    }
    _glide.value = 0;
    _glide.animateTo(1, duration: duration, curve: SadaMotion.spatialCurve);
  }

  @override
  void dispose() {
    _dragPosition.dispose();
    _glide.dispose();
    super.dispose();
  }

  void _commitSelection(int index) {
    if (index == selectedIndex || _releasedIndex == index) return;
    _releasedIndex = index;
    HapticFeedback.selectionClick();
    widget.onSelect(index);
    // Selection belongs to the router. If it doesn't change, return to its tab.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _releasedIndex != index) return;
      _releasedIndex = null;
      if (!_dragging) _settle();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  int? _indexAtLocalDx(double dx, RenderBox capsule) {
    final x = dx.clamp(0, capsule.size.width - 0.01);
    int? nearest;
    var nearestDistance = double.infinity;
    for (var index = 0; index < destinations.length; index++) {
      final tile = _tabKeys[index]?.currentContext?.findRenderObject();
      if (tile is! RenderBox || !tile.hasSize) continue;
      final left = tile.localToGlobal(Offset.zero, ancestor: capsule).dx;
      final right = left + tile.size.width;
      if (x >= left && x < right) return index;
      final distance = math.min((x - left).abs(), (x - right).abs());
      if (distance < nearestDistance) {
        nearest = index;
        nearestDistance = distance;
      }
    }
    return nearest;
  }

  void _onDragStart(DragStartDetails details) {
    final box = _capsuleKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    _glide.stop();
    _pillAtTouch = _pillPosition;
    _dragOrigin = details.localPosition;
    _dragDx = 0;
    setState(() {
      _dragging = true;
      _previewIndex = _indexAtLocalDx(_dragOrigin.dx, box);
    });
  }

  void _onDragUpdate(DragUpdateDetails details, double? stride) {
    if (!_dragging) return;
    final box = _capsuleKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) {
      _onDragCancel();
      return;
    }
    final pos = details.localPosition;
    final delta = pos - _dragOrigin;
    _dragDx = delta.dx;
    final verticalCompetes =
        delta.dy.abs() > 8 && delta.dx.abs() < delta.dy.abs() * 1.4;
    if (verticalCompetes ||
        pos.dy < -Space.xl ||
        pos.dy > box.size.height + Space.xl ||
        pos.dx < -Space.md ||
        pos.dx > box.size.width + Space.md) {
      _onDragCancel();
      return;
    }
    if (stride != null && !SadaMotion.shouldReduceMotion(context)) {
      _dragPosition.value = (_pillAtTouch + delta.dx * _direction / stride)
          .clamp(0, destinations.length - 1)
          .toDouble();
    }
    final index = _indexAtLocalDx(pos.dx, box);
    if (_previewIndex != index) setState(() => _previewIndex = index);
  }

  void _clearDrag() {
    setState(() {
      _dragging = false;
      _previewIndex = null;
    });
  }

  void _onDragCancel() {
    if (!_dragging) return;
    _clearDrag();
    _settle();
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    final deliberate = _dragDx.abs() >= SadaExpressiveNavigation._minCommitDrag;
    final vx = (details.primaryVelocity ?? 0) * _direction;
    int? target = _previewIndex;
    // A flick within the selected pill advances one tab, without wrapping.
    if (deliberate &&
        vx.abs() >= _flickVelocity &&
        (target == null || target == selectedIndex)) {
      final candidate = selectedIndex + (vx > 0 ? 1 : -1);
      if (candidate >= 0 && candidate < destinations.length) target = candidate;
    }
    _clearDrag();
    if (deliberate && target != null && target != selectedIndex) {
      _commitSelection(target);
    } else {
      _settle();
    }
  }

  List<({String label, String? hint, Widget icon, Widget selectedIcon})>
  get destinations => widget.destinations;
  int get selectedIndex => widget.selectedIndex;
  String get createLabel => widget.createLabel;
  VoidCallback? get onCreate => widget.onCreate;
  bool get showCreate => widget.showCreate;
  bool get capsuleTucked => widget.capsuleTucked;
  ValueChanged<bool>? get onCapsuleFocusChanged => widget.onCapsuleFocusChanged;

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
    return total +
        (showCreate ? SadaExpressiveNavigation.createExtent + Space.sm : 0) +
        Space.xs * 4;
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

    Widget wrapCapsule(Widget child, {bool scrub = true, double? stride}) =>
        Focus(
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
                  child: GestureDetector(
                    key: _capsuleKey,
                    behavior: HitTestBehavior.translucent,
                    excludeFromSemantics: true,
                    dragStartBehavior: DragStartBehavior.down,
                    onHorizontalDragStart: scrub && widget.enableScrub
                        ? _onDragStart
                        : null,
                    onHorizontalDragUpdate: scrub && widget.enableScrub
                        ? (details) => _onDragUpdate(details, stride)
                        : null,
                    onHorizontalDragEnd: scrub && widget.enableScrub
                        ? _onDragEnd
                        : null,
                    onHorizontalDragCancel: scrub && widget.enableScrub
                        ? _onDragCancel
                        : null,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );

    final create = SizedBox.square(
      dimension: SadaExpressiveNavigation.createExtent,
      child: IconButton.filled(
        key: const ValueKey('sada-nav-create'),
        tooltip: createLabel,
        onPressed: onCreate,
        icon: const Icon(Icons.add, size: 28),
        style: SadaExpressiveNavigation.createButtonStyle(context),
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
                final innerPadding = Space.xs * 2;
                final fullWidth = bounds.maxWidth - innerPadding;
                const createSlot =
                    SadaExpressiveNavigation.createExtent + Space.sm;
                // Keep the layout mode stable while the Create slot expands.
                final inline =
                    (fullWidth - createSlot - extra) / destinations.length >=
                    Space.xxxxl + Space.xs;
                final base = (fullWidth - extra) / destinations.length;
                final fallback =
                    base < Space.xxxl + Space.xs ||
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
                                    for (
                                      var i = 0;
                                      i < destinations.length;
                                      i++
                                    )
                                      Expanded(child: _destination(context, i)),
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
                        scrub: false,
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
                return AnimatedBuilder(
                  animation: _glide,
                  builder: (context, _) {
                    final createFraction = _createFraction;
                    final usable =
                        fullWidth - (inline ? createSlot * createFraction : 0);
                    final cell = (usable - extra) / destinations.length - 0.01;
                    final capsule = wrapCapsule(
                      Material(
                        key: const ValueKey('sada-nav-capsule'),
                        color: context.colors.surfaceContainer,
                        shape: SadaShapes.pill,
                        child: Padding(
                          padding: const EdgeInsets.all(Space.xs),
                          child: Stack(
                            clipBehavior: Clip.hardEdge,
                            children: [
                              PositionedDirectional(
                                start: 0,
                                width: cell + extra,
                                top: 0,
                                bottom: 0,
                                child: IgnorePointer(
                                  child: ValueListenableBuilder<double?>(
                                    valueListenable: _dragPosition,
                                    builder: (context, _, child) =>
                                        Transform.translate(
                                          offset: Offset(
                                            _pillPosition * cell * _direction,
                                            0,
                                          ),
                                          child: child,
                                        ),
                                    child: DecoratedBox(
                                      key: const ValueKey(
                                        'sada-nav-selection-pill',
                                      ),
                                      decoration: ShapeDecoration(
                                        shape: SadaShapes.pill,
                                        color: context.colors.primaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _tabBar(
                                Row(
                                  children: [
                                    for (
                                      var i = 0;
                                      i < destinations.length;
                                      i++
                                    )
                                      SizedBox(
                                        width: cell + extra * _labelAt(i),
                                        child: _destination(
                                          context,
                                          i,
                                          slidingPill: true,
                                          labelWidth: extra,
                                          labelProgress: _labelAt(i),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      stride: cell,
                    );
                    // Collapsing the slot is part of the same glide. The
                    // independent button is never scaled or partially tappable.
                    final createAvailable = showCreate && createFraction == 1;
                    final slot = createFraction == 0
                        ? const SizedBox.shrink()
                        : ClipRect(
                            child: Align(
                              alignment: inline
                                  ? AlignmentDirectional.centerStart
                                  : AlignmentDirectional.topEnd,
                              widthFactor: inline ? createFraction : 1,
                              heightFactor: inline ? 1 : createFraction,
                              child: Padding(
                                padding: inline
                                    ? const EdgeInsetsDirectional.only(
                                        start: Space.sm,
                                      )
                                    : const EdgeInsets.only(top: Space.xs),
                                child: ExcludeSemantics(
                                  excluding: !createAvailable,
                                  child: ExcludeFocus(
                                    excluding: !createAvailable,
                                    child: IgnorePointer(
                                      ignoring: !createAvailable,
                                      child: Opacity(
                                        opacity: createFraction,
                                        child: create,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                    if (inline) {
                      return Row(
                        children: [
                          Expanded(child: capsule),
                          slot,
                        ],
                      );
                    }
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [capsule, slot],
                    );
                  },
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
    bool slidingPill = false,
    double labelProgress = 0,
    double labelWidth = 0,
  }) => _NavDestinationTile(
    key: _tabKeys.putIfAbsent(index, GlobalKey.new),
    slidingPill: slidingPill,
    scrubbing: slidingPill && _dragging,
    index: index,
    destination: destinations[index],
    selected: index == selectedIndex,
    previewed: _previewIndex == index && index != selectedIndex,
    onSelect: _commitSelection,
    labeled: labeled,
    labelProgress: labelProgress,
    labelWidth: labelWidth,
  );
}

class _NavDestinationTile extends StatefulWidget {
  const _NavDestinationTile({
    required this.index,
    required this.destination,
    required this.selected,
    required this.onSelect,
    this.previewed = false,
    this.labeled = false,
    this.slidingPill = false,
    this.scrubbing = false,
    this.labelProgress = 0,
    this.labelWidth = 0,
    super.key,
  });

  final int index;
  final ({String label, String? hint, Widget icon, Widget selectedIcon})
  destination;
  final bool selected;
  final bool previewed;
  final ValueChanged<int> onSelect;
  final bool labeled;
  final bool slidingPill;
  final bool scrubbing;
  final double labelProgress;
  final double labelWidth;

  @override
  State<_NavDestinationTile> createState() => _NavDestinationTileState();
}

class _NavDestinationTileState extends State<_NavDestinationTile> {
  bool _pressed = false;

  void _handleTap() {
    // Re-tapping the active tab gives press feedback without replaying
    // selection animation, reloading the page, or jumping the list.
    if (widget.selected) return;
    widget.onSelect(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final selected = widget.selected;
    final foreground = (selected || widget.previewed)
        ? context.colors.onPrimaryContainer
        : context.colors.onSurfaceVariant;
    final selectionDuration = SadaMotion.duration(
      context,
      SadaExpressiveNavigation._selectionDuration,
    );
    final iconWidget = IconTheme.merge(
      data: IconThemeData(size: 24, color: foreground),
      child: AnimatedSwitcher(
        duration: reduceMotion ? Duration.zero : SadaMotion.standard,
        switchInCurve: SadaMotion.spatialCurve,
        switchOutCurve: SadaMotion.effectsCurve,
        transitionBuilder: (child, animation) => reduceMotion
            ? child
            : FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
        child: KeyedSubtree(
          key: ValueKey(selected),
          child: selected
              ? widget.destination.selectedIcon
              : widget.destination.icon,
        ),
      ),
    );
    final label = Text(
      widget.destination.label,
      style: context.text.labelLarge?.copyWith(
        color: foreground,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      textAlign: TextAlign.center,
    );

    // Only the glyph compresses slightly on press; bounds & label stay still.
    final pressedIcon = AnimatedScale(
      scale: _pressed && !reduceMotion ? 0.92 : 1.0,
      duration: reduceMotion
          ? Duration.zero
          : SadaExpressiveNavigation._pressDuration,
      curve: SadaMotion.spatialCurve,
      child: iconWidget,
    );

    // Keep glyphs intact during the slide. Only reveal text once even the
    // widest label fits; the last gutter of width is the fade range.
    final labelOpacity =
        (1 - (1 - widget.labelProgress) * widget.labelWidth / (Space.xs * 2))
            .clamp(0, 1)
            .toDouble();
    final content = widget.labeled
        ? Padding(
            padding: const EdgeInsets.all(Space.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                pressedIcon,
                const SizedBox(height: Space.xs),
                label,
              ],
            ),
          )
        : SizedBox(
            height: Space.xxxxl,
            child: Row(
              children: [
                Expanded(child: Center(child: pressedIcon)),
                if (widget.labelProgress > 0)
                  SizedBox(
                    width: widget.labelWidth * widget.labelProgress,
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: AlignmentDirectional.centerStart,
                        minWidth: widget.labelWidth,
                        maxWidth: widget.labelWidth,
                        child: Opacity(
                          opacity: labelOpacity,
                          child: AnimatedOpacity(
                            opacity: widget.scrubbing && !reduceMotion ? 0 : 1,
                            duration: SadaMotion.duration(
                              context,
                              SadaMotion.fast,
                            ),
                            curve: SadaMotion.effectsCurve,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: label,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );

    return Semantics(
      key: ValueKey('sada-nav-destination-${widget.index}'),
      role: SemanticsRole.tab,
      selected: selected,
      label: widget.destination.label,
      hint: widget.destination.hint,
      onTap: _handleTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: widget.destination.label,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              // Fixed-layout fallback uses its own pill; scrubbing only previews.
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: selected && !widget.slidingPill
                        ? 1.0
                        : widget.previewed && !widget.slidingPill
                        ? 0.45
                        : 0.0,
                    duration: widget.previewed
                        ? (reduceMotion
                              ? Duration.zero
                              : SadaExpressiveNavigation._pressDuration)
                        : selectionDuration,
                    curve: SadaMotion.effectsCurve,
                    child: AnimatedScale(
                      scale: selected || widget.previewed || reduceMotion
                          ? 1.0
                          : 0.92,
                      duration: selectionDuration,
                      curve: SadaMotion.spatialCurve,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: SadaShapes.pill,
                          color: context.colors.primaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                shape: SadaShapes.pill,
                child: InkWell(
                  customBorder: SadaShapes.pill,
                  splashColor: context.colors.onPrimaryContainer.withValues(
                    alpha: 0.1,
                  ),
                  highlightColor: context.colors.onPrimaryContainer.withValues(
                    alpha: 0.06,
                  ),
                  onHighlightChanged: (highlighted) {
                    if (_pressed != highlighted) {
                      setState(() => _pressed = highlighted);
                    }
                  },
                  onTap: _handleTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Space.xxxxl),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
