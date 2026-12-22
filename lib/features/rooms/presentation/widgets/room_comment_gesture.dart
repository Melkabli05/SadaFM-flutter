import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Horizontal reply preserves the comments scroll and the system Back edge.
class RoomCommentGesture extends StatefulWidget {
  const RoomCommentGesture({
    required this.label,
    required this.onOpenActions,
    required this.onReplySelected,
    required this.child,
    this.selected = false,
    this.jumpHighlighted = false,
    super.key,
  });

  final String label;
  final VoidCallback onOpenActions;
  final VoidCallback? onReplySelected;
  final Widget child;
  final bool selected, jumpHighlighted;

  @override
  State<RoomCommentGesture> createState() => _RoomCommentGestureState();
}

class _RoomCommentGestureState extends State<RoomCommentGesture> {
  static const _replyDistance = 72.0;
  static const _replyThreshold = 52.0;
  static const _systemGestureInset = 28.0;

  double _replyDrag = 0;
  double? _pointerDownGlobalX;
  bool _dragStartedAwayFromSystemEdge = false;
  bool _thresholdFeedbackSent = false;
  bool _focused = false;

  void _startReplyDrag(DragStartDetails details) {
    final width = MediaQuery.sizeOf(context).width;
    final globalX = _pointerDownGlobalX ?? details.globalPosition.dx;
    final systemInsets = MediaQuery.systemGestureInsetsOf(context);
    final startInset = systemInsets.left > _systemGestureInset
        ? systemInsets.left
        : _systemGestureInset;
    final endInset = systemInsets.right > _systemGestureInset
        ? systemInsets.right
        : _systemGestureInset;
    _dragStartedAwayFromSystemEdge =
        globalX >= startInset && width - globalX >= endInset;
    _thresholdFeedbackSent = false;
  }

  void _updateReplyDrag(DragUpdateDetails details) {
    if (!_dragStartedAwayFromSystemEdge || widget.onReplySelected == null) {
      return;
    }
    final delta = Directionality.of(context).name == 'ltr'
        ? details.delta.dx
        : -details.delta.dx;
    final next = (_replyDrag + delta).clamp(0.0, _replyDistance);
    if (next == _replyDrag) return;
    setState(() => _replyDrag = next);
    if (!_thresholdFeedbackSent && next >= _replyThreshold) {
      _thresholdFeedbackSent = true;
      unawaited(HapticFeedback.selectionClick());
    } else if (_thresholdFeedbackSent && next < _replyThreshold) {
      _thresholdFeedbackSent = false;
    }
  }

  void _endReplyDrag(DragEndDetails details) {
    if (_dragStartedAwayFromSystemEdge && _replyDrag >= _replyThreshold) {
      widget.onReplySelected?.call();
    }
    _resetReplyDrag();
  }

  void _cancelReplyDrag() => _resetReplyDrag();

  void _resetReplyDrag() {
    _dragStartedAwayFromSystemEdge = false;
    _thresholdFeedbackSent = false;
    if (_replyDrag != 0 && mounted) setState(() => _replyDrag = 0);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: widget.label,
    liveRegion: widget.jumpHighlighted,
    hint: context.l.commentActions,
    customSemanticsActions: {
      CustomSemanticsAction(label: context.l.commentActions):
          widget.onOpenActions,
      CustomSemanticsAction(label: context.l.reply): ?widget.onReplySelected,
    },
    onTap: widget.onOpenActions,
    onLongPress: widget.onOpenActions,
    child: Focus(
      debugLabel: 'Room comment actions',
      onFocusChange: (focused) => setState(() => _focused = focused),
      onKeyEvent: (node, event) {
        if (!node.hasPrimaryFocus || event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.space ||
            key == LogicalKeyboardKey.contextMenu ||
            (key == LogicalKeyboardKey.f10 &&
                HardwareKeyboard.instance.isShiftPressed)) {
          widget.onOpenActions();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Listener(
        onPointerDown: (event) => _pointerDownGlobalX = event.position.dx,
        onPointerUp: (_) => _pointerDownGlobalX = null,
        onPointerCancel: (_) => _pointerDownGlobalX = null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onLongPress: widget.onOpenActions,
          onHorizontalDragStart: widget.onReplySelected == null
              ? null
              : _startReplyDrag,
          onHorizontalDragUpdate: widget.onReplySelected == null
              ? null
              : _updateReplyDrag,
          onHorizontalDragEnd: widget.onReplySelected == null
              ? null
              : _endReplyDrag,
          onHorizontalDragCancel: widget.onReplySelected == null
              ? null
              : _cancelReplyDrag,
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              if (_replyDrag > 0)
                PositionedDirectional(
                  start: Space.md,
                  child: ExcludeSemantics(
                    child: Opacity(
                      opacity: (_replyDrag / _replyThreshold).clamp(0, 1),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _thresholdFeedbackSent
                              ? context.colors.primary
                              : context.colors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(Space.xs),
                          child: Icon(
                            Icons.reply,
                            color: _thresholdFeedbackSent
                                ? context.colors.onPrimary
                                : context.colors.onPrimaryContainer,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              AnimatedContainer(
                duration: _replyDrag == 0
                    ? SadaMotion.duration(context, SadaMotion.fast)
                    : Duration.zero,
                curve: SadaMotion.spatialCurve,
                transform: Matrix4.translationValues(
                  Directionality.of(context) == TextDirection.ltr
                      ? _replyDrag
                      : -_replyDrag,
                  0,
                  0,
                ),
                decoration: BoxDecoration(
                  color: widget.jumpHighlighted
                      ? context.colors.primaryContainer
                      : widget.selected
                      ? context.colors.surfaceContainerHigh
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(SadaRadii.commentBubble),
                ),
                foregroundDecoration: _focused
                    ? BoxDecoration(
                        border: Border.all(
                          color: context.colors.primary,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(
                          SadaRadii.commentBubble,
                        ),
                      )
                    : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: Space.xxxxl),
                  child: KeyedSubtree(
                    key: widget.jumpHighlighted
                        ? const ValueKey('room-original-highlight')
                        : null,
                    child: widget.child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
