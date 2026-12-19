import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

typedef ChatInboxSwipeAction = ({
  String label,
  IconData icon,
  VoidCallback onPressed,
});

/// Touch shortcuts to existing inbox actions. A drag never invokes them.
class ChatInboxSwipe extends StatefulWidget {
  const ChatInboxSwipe({
    required this.open,
    required this.onOpenChanged,
    required this.actions,
    this.enabled = true,
    required this.child,
    super.key,
  });

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final List<ChatInboxSwipeAction> actions;
  final bool enabled;
  final Widget child;

  @override
  State<ChatInboxSwipe> createState() => _ChatInboxSwipeState();
}

class _ChatInboxSwipeState extends State<ChatInboxSwipe>
    with SingleTickerProviderStateMixin {
  static const _width = 128.0;
  static const _threshold = 44.0;
  static const _edge = 24.0;

  late final _position = AnimationController(
    vsync: this,
    upperBound: _width,
    value: widget.open ? _width : 0,
  );
  bool _dragging = false;

  @override
  void didUpdateWidget(ChatInboxSwipe oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) _settle(widget.open);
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
    _position.value = (_position.value + towardStart).clamp(0.0, _width);
  }

  void _settle(bool open) {
    _dragging = false;
    final target = open ? _width : 0.0;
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
    final open = widget.open
        ? _position.value > _width - _threshold
        : _position.value >= _threshold;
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
    final enabled = widget.enabled;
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
          final distance = _position.value;
          final canActivate = enabled && widget.open && distance == _width;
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
