import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

typedef SwipeActionRevealAction = ({
  String label,
  IconData icon,
  VoidCallback onPressed,
});

enum SwipeRevealSide { leading, trailing }

/// Touch shortcuts to existing inbox actions. Only a settled action can be tapped.
class SwipeActionReveal extends StatefulWidget {
  const SwipeActionReveal({
    required this.side,
    required this.onSideChanged,
    required this.actions,
    this.leadingActions = const [],
    this.enabled = true,
    this.destructiveSide,
    this.onFullSwipe,
    required this.child,
    super.key,
  });

  final SwipeRevealSide? side;
  final ValueChanged<SwipeRevealSide?> onSideChanged;
  final List<SwipeActionRevealAction> actions, leadingActions;
  final bool enabled;
  final SwipeRevealSide? destructiveSide;

  /// Optional shortcut on [destructiveSide] to open a confirmation.
  /// It must not apply a mutation directly.
  final VoidCallback? onFullSwipe;
  final Widget child;

  @override
  State<SwipeActionReveal> createState() => _SwipeActionRevealState();
}

class _SwipeActionRevealState extends State<SwipeActionReveal>
    with SingleTickerProviderStateMixin {
  static const _actionSlot = 52.0;
  double get _trailingWidth => widget.actions.length * _actionSlot;
  double get _leadingWidth => widget.leadingActions.length * _actionSlot;
  double _target(SwipeRevealSide? side) => switch (side) {
    SwipeRevealSide.trailing => _trailingWidth,
    SwipeRevealSide.leading => -_leadingWidth,
    null => 0,
  };
  static const _threshold = 44.0;
  static const _confirmationThreshold = 128.0;
  static const _confirmationDragLimit = 160.0;
  static const _edge = 24.0;

  late final _position = AnimationController.unbounded(
    vsync: this,
    value: _target(widget.side),
  );
  bool _dragging = false;
  bool _fullSwipeFeedback = false;
  double _dragDistance = 0, _releaseVelocity = 0;
  double? _closingSign, _settlingTo;

  SwipeRevealSide _sideOf(double offset) =>
      offset < 0 ? SwipeRevealSide.leading : SwipeRevealSide.trailing;

  bool _canArm(SwipeRevealSide side) =>
      widget.onFullSwipe != null && side == widget.destructiveSide;

  bool get _fullSwipeReady {
    final side = _sideOf(_dragDistance);
    return _canArm(side) && _dragDistance.abs() >= _confirmationThreshold;
  }

  @override
  void didUpdateWidget(SwipeActionReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actions.length != widget.actions.length ||
        oldWidget.leadingActions.length != widget.leadingActions.length ||
        oldWidget.side != widget.side ||
        oldWidget.enabled != widget.enabled) {
      final side = widget.enabled ? widget.side : null;
      if (_settlingTo != _target(side)) {
        _position.stop();
        _settle(side);
      }
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _startDrag(DragStartDetails details) {
    final x = details.globalPosition.dx;
    final insets = MediaQuery.systemGestureInsetsOf(context);
    _dragging =
        x >= math.max(_edge, insets.left) &&
        MediaQuery.sizeOf(context).width - x >= math.max(_edge, insets.right);
    if (_dragging) {
      _position.stop();
      _closingSign = null;
      _settlingTo = null;
      _releaseVelocity = 0;
      _dragDistance = _position.value.clamp(-_leadingWidth, _trailingWidth);
      _fullSwipeFeedback = false;
    }
  }

  void _updateDrag(DragUpdateDetails details) {
    if (!_dragging) return;
    final delta = details.delta.dx;
    final towardStart = Directionality.of(context) == TextDirection.ltr
        ? -delta
        : delta;
    _dragDistance = (_dragDistance + towardStart).clamp(
      _canArm(SwipeRevealSide.leading)
          ? -_confirmationDragLimit
          : -_leadingWidth,
      _canArm(SwipeRevealSide.trailing)
          ? _confirmationDragLimit
          : _trailingWidth,
    );
    final revealed = _dragDistance.clamp(-_leadingWidth, _trailingWidth);
    // Only the confirmation gesture has a second, resistant part.
    _position.value =
        _canArm(_sideOf(_dragDistance)) &&
            !SadaMotion.shouldReduceMotion(context)
        ? revealed + (_dragDistance - revealed) * .30
        : revealed;
    if (_fullSwipeReady && !_fullSwipeFeedback) {
      _fullSwipeFeedback = true;
      HapticFeedback.lightImpact();
    }
  }

  void _settle(SwipeRevealSide? side) {
    _dragging = false;
    final target = _target(side);
    _settlingTo = target;
    final start = _position.value;
    final remaining = target - start;
    final released = _releaseVelocity;
    _releaseVelocity = 0;
    _closingSign = target == 0 ? start.sign : null;
    if (SadaMotion.shouldReduceMotion(context) || remaining.abs() < .01) {
      _position.value = target;
      return;
    }
    final velocity = remaining * released > 0 ? released : 0.0;
    _position.animateWith(
      SpringSimulation(
        Springs.expressiveFastSpatial,
        start,
        target,
        velocity,
        snapToEnd: true,
        tolerance: const Tolerance(distance: .01, velocity: 1),
      ),
    );
  }

  void _endDrag(DragEndDetails details) {
    if (!_dragging) return;
    final physicalVelocity = details.primaryVelocity ?? 0;
    _releaseVelocity =
        (Directionality.of(context) == TextDirection.ltr
                ? -physicalVelocity
                : physicalVelocity)
            .clamp(-800.0, 800.0);
    final fullSwipe = widget.onFullSwipe;
    if (fullSwipe != null && _fullSwipeReady) {
      _settle(null);
      if (widget.side != null) widget.onSideChanged(null);
      fullSwipe();
      return;
    }
    final distance = _position.value;
    final current = widget.side;
    final next =
        current != null && (distance - _target(current)).abs() < _threshold
        ? current
        : distance >= _threshold && current != SwipeRevealSide.trailing
        ? SwipeRevealSide.trailing
        : -distance >= _threshold && current != SwipeRevealSide.leading
        ? SwipeRevealSide.leading
        : null;
    _settle(next);
    if (next != widget.side) widget.onSideChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enabled =
        widget.enabled &&
        (widget.actions.isNotEmpty || widget.leadingActions.isNotEmpty);
    return TapRegion(
      onTapOutside: widget.side != null
          ? (_) => widget.onSideChanged(null)
          : null,
      child: AnimatedBuilder(
        animation: _position,
        child: GestureDetector(
          supportedDevices: const {PointerDeviceKind.touch},
          dragStartBehavior: DragStartBehavior.down,
          excludeFromSemantics: true,
          onHorizontalDragStart: enabled ? _startDrag : null,
          onHorizontalDragUpdate: enabled ? _updateDrag : null,
          onHorizontalDragEnd: enabled ? _endDrag : null,
          onHorizontalDragCancel: enabled ? () => _settle(widget.side) : null,
          child: widget.child,
        ),
        builder: (context, child) {
          final raw = _position.value;
          // Do not flash the opposite rail as a closing spring crosses rest.
          final distance = _closingSign != null && raw * _closingSign! < 0
              ? 0.0
              : raw;
          final side = _sideOf(distance);
          final leading = side == SwipeRevealSide.leading;
          final destructive = side == widget.destructiveSide;
          final armed = _dragging && destructive && _fullSwipeReady;
          final colors = Theme.of(context).colorScheme;
          final width = leading ? _leadingWidth : _trailingWidth;
          final actions = leading ? widget.leadingActions : widget.actions;
          final canActivate =
              enabled &&
              widget.side != null &&
              !_dragging &&
              !_position.isAnimating &&
              (distance - _target(widget.side)).abs() < .01;

          Widget actionPill(int index, SwipeActionRevealAction action) {
            final outermost = index == (leading ? 0 : actions.length - 1);
            final (surface, ink) = switch ((destructive, armed, outermost)) {
              (true, true, _) => (colors.error, colors.onError),
              (true, false, _) => (
                colors.errorContainer,
                colors.onErrorContainer,
              ),
              (_, _, true) => (colors.primary, colors.onPrimary),
              _ => (colors.primaryContainer, colors.onPrimaryContainer),
            };
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: IconButton.filled(
                  tooltip: action.label,
                  icon: Icon(action.icon),
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                    padding: EdgeInsets.zero,
                    shape: const StadiumBorder(),
                    backgroundColor: surface,
                    foregroundColor: ink,
                    animationDuration: SadaMotion.duration(
                      context,
                      SadaMotion.fast,
                    ),
                  ),
                  onPressed: () {
                    widget.onSideChanged(null);
                    action.onPressed();
                  },
                ),
              ),
            );
          }

          return ClipRect(
            child: Stack(
              children: [
                Transform.translate(
                  offset: Offset(rtl ? distance : -distance, 0),
                  child: ClipRRect(
                    clipBehavior: distance == 0 ? Clip.none : Clip.antiAlias,
                    borderRadius: BorderRadius.circular(
                      16 * (distance.abs() / 24).clamp(0.0, 1.0),
                    ),
                    child: child,
                  ),
                ),
                if (distance != 0 && width > 0)
                  PositionedDirectional(
                    start: leading ? -distance - width : null,
                    end: leading ? null : distance - width,
                    width: width,
                    top: 0,
                    bottom: 0,
                    child: ExcludeFocus(
                      excluding: !canActivate,
                      child: ExcludeSemantics(
                        excluding: !canActivate,
                        child: IgnorePointer(
                          ignoring: !canActivate,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (index, action) in actions.indexed)
                                actionPill(index, action),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
