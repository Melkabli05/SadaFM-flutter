import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

typedef SwipeActionRevealAction = ({
  String label,
  IconData icon,
  VoidCallback onPressed,
});

/// Touch shortcuts to existing inbox actions. A drag never invokes them.
class SwipeActionReveal extends StatefulWidget {
  const SwipeActionReveal({
    required this.open,
    required this.onOpenChanged,
    required this.actions,
    this.enabled = true,
    this.destructive = false,
    required this.child,
    super.key,
  });

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final List<SwipeActionRevealAction> actions;
  final bool enabled, destructive;
  final Widget child;

  @override
  State<SwipeActionReveal> createState() => _SwipeActionRevealState();
}

class _SwipeActionRevealState extends State<SwipeActionReveal>
    with SingleTickerProviderStateMixin {
  double get _width => widget.actions.length * 64.0;
  static const _threshold = 44.0;
  static const _edge = 24.0;

  late final _position = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
  );
  bool _dragging = false;

  @override
  void didUpdateWidget(SwipeActionReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actions.length != widget.actions.length) {
      _position.stop();
      _settle(widget.open);
    } else if (oldWidget.open != widget.open) {
      _settle(widget.open);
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
    if (_dragging) _position.stop();
  }

  void _updateDrag(DragUpdateDetails details) {
    if (!_dragging) return;
    final delta = details.delta.dx;
    final towardStart = Directionality.of(context) == TextDirection.ltr
        ? -delta
        : delta;
    _position.value = (_position.value + towardStart / _width).clamp(0.0, 1.0);
  }

  void _settle(bool open) {
    _dragging = false;
    final target = open ? 1.0 : 0.0;
    final duration = SadaMotion.duration(context, SadaMotion.standard);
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
    final distance = _position.value * _width;
    final open = widget.open
        ? distance > _width - _threshold
        : distance >= _threshold;
    if (open == widget.open) {
      _settle(open);
    } else {
      _dragging = false;
      widget.onOpenChanged(open);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enabled = widget.enabled && widget.actions.isNotEmpty;
    return TapRegion(
      onTapOutside: widget.open ? (_) => widget.onOpenChanged(false) : null,
      child: AnimatedBuilder(
        animation: _position,
        child: GestureDetector(
          supportedDevices: const {PointerDeviceKind.touch},
          dragStartBehavior: DragStartBehavior.down,
          excludeFromSemantics: true,
          onHorizontalDragStart: enabled ? _startDrag : null,
          onHorizontalDragUpdate: enabled ? _updateDrag : null,
          onHorizontalDragEnd: enabled ? (_) => _endDrag() : null,
          onHorizontalDragCancel: enabled ? () => _settle(widget.open) : null,
          child: widget.child,
        ),
        builder: (context, child) {
          final distance = _position.value * _width;
          final canActivate = enabled && widget.open && _position.isCompleted;
          return ClipRect(
            child: Stack(
              children: [
                Transform.translate(
                  offset: Offset(rtl ? distance : -distance, 0),
                  child: child,
                ),
                if (distance > 0)
                  PositionedDirectional(
                    end: distance - _width,
                    width: _width,
                    top: 0,
                    bottom: 0,
                    child: ExcludeFocus(
                      excluding: !canActivate,
                      child: ExcludeSemantics(
                        excluding: !canActivate,
                        child: IgnorePointer(
                          ignoring: !canActivate,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (final action in widget.actions)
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
                                    widget.onOpenChanged(false);
                                    action.onPressed();
                                  },
                                ),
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
