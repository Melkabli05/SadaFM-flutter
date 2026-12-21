import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

typedef SwipeActionRevealAction = ({
  String label,
  IconData icon,
  VoidCallback onPressed,
});

enum SwipeRevealSide { leading, trailing }

/// Touch shortcuts to existing inbox actions. A drag never invokes them.
class SwipeActionReveal extends StatefulWidget {
  const SwipeActionReveal({
    required this.side,
    required this.onSideChanged,
    required this.actions,
    this.leadingActions = const [],
    this.enabled = true,
    this.destructive = false,
    this.onFullSwipe,
    required this.child,
    super.key,
  });

  final SwipeRevealSide? side;
  final ValueChanged<SwipeRevealSide?> onSideChanged;
  final List<SwipeActionRevealAction> actions, leadingActions;
  final bool enabled, destructive;

  /// Optional shortcut to open a confirmation, never to apply a mutation.
  final VoidCallback? onFullSwipe;
  final Widget child;

  @override
  State<SwipeActionReveal> createState() => _SwipeActionRevealState();
}

class _SwipeActionRevealState extends State<SwipeActionReveal>
    with SingleTickerProviderStateMixin {
  double get _trailingWidth => widget.actions.length * 64.0;
  double get _leadingWidth => widget.leadingActions.length * 64.0;
  double _target(SwipeRevealSide? side) => switch (side) {
    SwipeRevealSide.trailing => _trailingWidth,
    SwipeRevealSide.leading => -_leadingWidth,
    null => 0,
  };
  static const _threshold = 44.0;
  static const _edge = 24.0;

  late final _position = AnimationController.unbounded(
    vsync: this,
    value: _target(widget.side),
  );
  bool _dragging = false;
  bool _fullSwipeFeedback = false;
  double _dragDistance = 0;

  bool get _fullSwipeReady {
    final width = _dragDistance < 0 ? _leadingWidth : _trailingWidth;
    return widget.onFullSwipe != null &&
        width > 0 &&
        _dragDistance.abs() >= width * 2;
  }

  @override
  void didUpdateWidget(SwipeActionReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actions.length != widget.actions.length ||
        oldWidget.leadingActions.length != widget.leadingActions.length ||
        oldWidget.side != widget.side ||
        oldWidget.enabled != widget.enabled) {
      _position.stop();
      _settle(widget.enabled ? widget.side : null);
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
    final fullSwipe = widget.onFullSwipe != null;
    final limit = fullSwipe ? 2.5 : 1.0;
    _dragDistance = (_dragDistance + towardStart).clamp(
      -_leadingWidth * limit,
      _trailingWidth * limit,
    );
    final revealed = _dragDistance.clamp(-_leadingWidth, _trailingWidth);
    _position.value = fullSwipe && !SadaMotion.shouldReduceMotion(context)
        ? revealed + (_dragDistance - revealed) * .3
        : revealed;
    if (_fullSwipeReady && !_fullSwipeFeedback) {
      _fullSwipeFeedback = true;
      HapticFeedback.lightImpact();
    }
  }

  void _settle(SwipeRevealSide? side) {
    _dragging = false;
    final target = _target(side);
    final remaining = (target - _position.value).abs();
    final duration = SadaMotion.duration(
      context,
      widget.destructive && remaining <= _threshold
          ? SadaMotion.fast
          : SadaMotion.standard,
    );
    if (duration == Duration.zero) {
      _position.value = target;
    } else {
      _position.animateTo(
        target,
        duration: duration,
        curve: SadaMotion.spatialCurve,
      );
    }
  }

  void _endDrag() {
    if (!_dragging) return;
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
    if (next == widget.side) {
      _settle(next);
    } else {
      _dragging = false;
      if (widget.destructive && next != null) {
        HapticFeedback.selectionClick();
      }
      widget.onSideChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final animateAction =
        widget.destructive && !SadaMotion.shouldReduceMotion(context);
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
          onHorizontalDragEnd: enabled ? (_) => _endDrag() : null,
          onHorizontalDragCancel: enabled ? () => _settle(widget.side) : null,
          child: widget.child,
        ),
        builder: (context, child) {
          final distance = _position.value;
          final leading = distance < 0;
          final width = leading ? _leadingWidth : _trailingWidth;
          final actions = leading ? widget.leadingActions : widget.actions;
          final progress = animateAction && width > 0
              ? SadaMotion.effectsCurve.transform(
                  (distance.abs() / width).clamp(0.0, 1.0),
                )
              : 1.0;
          final canActivate =
              enabled &&
              widget.side != null &&
              !_dragging &&
              !_position.isAnimating &&
              (distance - _target(widget.side)).abs() < .01;
          final rail = Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final action in actions)
                IconButton.filledTonal(
                  tooltip: action.label,
                  icon: Icon(action.icon),
                  style: widget.destructive
                      ? IconButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .errorContainer,
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onErrorContainer,
                        )
                      : null,
                  onPressed: () {
                    widget.onSideChanged(null);
                    action.onPressed();
                  },
                ),
            ],
          );
          return ClipRect(
            child: Stack(
              children: [
                Transform.translate(
                  offset: Offset(rtl ? distance : -distance, 0),
                  child: child,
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
                          child: !animateAction
                              ? rail
                              : Opacity(
                                  opacity: progress,
                                  child: Transform.scale(
                                    scale: .84 + .16 * progress,
                                    child: rail,
                                  ),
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
