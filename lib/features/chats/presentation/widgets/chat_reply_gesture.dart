import 'dart:async';

import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// A directional reply shortcut; the message menu remains the accessible
/// alternative. Dragging never sends a message or changes keyboard focus.
class ChatReplyGesture extends StatefulWidget {
  const ChatReplyGesture({
    required this.child,
    required this.onReply,
    super.key,
  });

  final Widget child;
  final VoidCallback? onReply;

  @override
  State<ChatReplyGesture> createState() => _ChatReplyGestureState();
}

class _ChatReplyGestureState extends State<ChatReplyGesture> {
  static const _edge = 28.0;
  static const _threshold = 52.0;
  static const _distance = 72.0;

  double _offset = 0;
  bool _canDrag = false;
  bool _crossed = false;

  void _start(DragDownDetails details) {
    final inset = MediaQuery.systemGestureInsetsOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final x = details.globalPosition.dx;
    _canDrag =
        x >= _edge &&
        x >= inset.left &&
        width - x >= _edge &&
        width - x >= inset.right;
  }

  void _update(DragUpdateDetails details) {
    if (!_canDrag) return;
    final next = (_offset + details.delta.dx * _direction).clamp(
      0.0,
      _distance,
    );
    if (next == _offset) return;
    setState(() => _offset = next);
    if (!_crossed && next >= _threshold) {
      _crossed = true;
      unawaited(HapticFeedback.selectionClick());
    } else if (_crossed && next < _threshold) {
      _crossed = false;
    }
  }

  void _end(DragEndDetails _) {
    final shouldReply = _canDrag && _offset >= _threshold;
    _reset();
    if (shouldReply) widget.onReply?.call();
  }

  void _reset() {
    _canDrag = _crossed = false;
    if (_offset != 0) setState(() => _offset = 0);
  }

  int get _direction =>
      Directionality.of(context) == TextDirection.ltr ? 1 : -1;

  @override
  Widget build(BuildContext context) {
    if (widget.onReply == null) return widget.child;
    final reached = _offset >= _threshold;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      dragStartBehavior: DragStartBehavior.down,
      supportedDevices: const {
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      },
      onHorizontalDragDown: _start,
      onHorizontalDragUpdate: _update,
      onHorizontalDragEnd: _end,
      onHorizontalDragCancel: _reset,
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        clipBehavior: Clip.none,
        children: [
          if (_offset > 0)
            PositionedDirectional(
              start: Space.xs,
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: (_offset / _threshold).clamp(0, 1),
                  child: Material(
                    shape: const CircleBorder(),
                    color: reached
                        ? context.colors.primary
                        : context.colors.primaryContainer,
                    child: SizedBox.square(
                      dimension: Space.xxl,
                      child: Icon(
                        Icons.reply,
                        size: Space.page,
                        color: reached
                            ? context.colors.onPrimary
                            : context.colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: _offset == 0
                ? SadaMotion.duration(context, SadaMotion.fast)
                : Duration.zero,
            curve: SadaMotion.spatialCurve,
            transform: Matrix4.translationValues(_offset * _direction, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
