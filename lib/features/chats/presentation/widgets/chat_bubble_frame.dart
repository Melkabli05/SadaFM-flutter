import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_reply_gesture.dart';

/// Data-free bubble used by both fixture and signed-in conversations.
class ChatBubbleFrame extends StatelessWidget {
  const ChatBubbleFrame({
    required this.own,
    required this.child,
    this.highlighted = false,
    this.connectedBefore = false,
    this.connectedAfter = false,
    this.transparentMedia = false,
    this.accent,
    this.maxBubbleWidth = 520,
    this.action,
    this.footer,
    this.onLongPress,
    this.onDoubleTap,
    this.onSwipeReply,
    this.customSemanticsActions,
    super.key,
  });

  final bool own,
      highlighted,
      connectedBefore,
      connectedAfter,
      transparentMedia;
  final Widget child;
  final SadaAccent? accent;
  final double maxBubbleWidth;
  final Widget? action, footer;
  final VoidCallback? onLongPress, onDoubleTap, onSwipeReply;
  final Map<CustomSemanticsAction, VoidCallback>? customSemanticsActions;

  @override
  Widget build(BuildContext context) {
    final tone = accent?.colors(context.colors);
    final color = highlighted
        ? context.colors.tertiaryContainer
        : transparentMedia
        ? Colors.transparent
        : tone?.container ??
              (own
                  ? context.colors.primaryContainer
                  : context.colors.surfaceContainer);
    final ink = highlighted
        ? context.colors.onTertiaryContainer
        : tone?.onContainer ??
              (own
                  ? context.colors.onPrimaryContainer
                  : context.colors.onSurface);
    const corner = Radius.circular(SadaRadii.messageBubble);
    const joined = Radius.circular(SadaRadii.joinedBubble);
    final shape = BorderRadiusDirectional.only(
      topStart: !own && connectedBefore ? joined : corner,
      topEnd: own && connectedBefore ? joined : corner,
      bottomStart: !own && connectedAfter ? joined : corner,
      bottomEnd: own && connectedAfter ? joined : corner,
    ).resolve(Directionality.of(context));
    final bubble = Semantics(
      customSemanticsActions: customSemanticsActions,
      child: Material(
        color: color,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onLongPress: onLongPress,
          onDoubleTap: onDoubleTap,
          borderRadius: shape,
          child: Padding(
            padding: transparentMedia
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.sm,
                  ),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: ink),
              child: child,
            ),
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: own
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: math.min(
              maxBubbleWidth,
              constraints.maxWidth *
                  (SadaLayout.stacksForLargeText(context, at: 16) ? .98 : .93),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              top: connectedBefore ? Space.xs / 2 : Space.sm,
              bottom: Space.xs / 2,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: own
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                ChatReplyGesture(
                  onReply: onSwipeReply,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (own && action != null) action!,
                      Flexible(child: bubble),
                      if (!own && action != null) action!,
                    ],
                  ),
                ),
                if (footer case final content?)
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: !own && action != null ? Space.xs : 0,
                      end: own && action != null ? Space.xs : 0,
                    ),
                    child: content,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChatReplyQuote extends StatelessWidget {
  const ChatReplyQuote({required this.text, this.onTap, super.key});
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final largeText = SadaLayout.stacksForLargeText(context, at: 12);
    final content = Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.sm,
        Space.xs,
        Space.sm,
        Space.xs,
      ),
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: context.colors.primary, width: 2),
        ),
      ),
      child: Text(
        text,
        maxLines: largeText ? null : 2,
        overflow: largeText ? null : TextOverflow.ellipsis,
        style: context.text.bodySmall?.copyWith(
          color: context.colors.onSurface,
        ),
      ),
    );
    return Material(
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.medium,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Tooltip(
              message: context.l.dmOpenOriginal,
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: Space.xxxxl,
                      minHeight: Space.xxxxl,
                    ),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      alignment: AlignmentDirectional.centerStart,
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
