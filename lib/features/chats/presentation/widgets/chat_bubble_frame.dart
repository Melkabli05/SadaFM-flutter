import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Data-free bubble used by both fixture and signed-in conversations.
class ChatBubbleFrame extends StatelessWidget {
  const ChatBubbleFrame({
    required this.own,
    required this.child,
    this.highlighted = false,
    this.action,
    this.footer,
    this.onLongPress,
    super.key,
  });

  final bool own, highlighted;
  final Widget child;
  final Widget? action, footer;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final color = highlighted
        ? context.colors.tertiaryContainer
        : own
        ? context.colors.primaryContainer
        : context.colors.surfaceContainerHigh;
    final ink = highlighted
        ? context.colors.onTertiaryContainer
        : own
        ? context.colors.onPrimaryContainer
        : context.colors.onSurface;
    final bubble = Material(
      color: color,
      borderRadius: BorderRadiusDirectional.only(
        topStart: const Radius.circular(20),
        topEnd: const Radius.circular(20),
        bottomStart: Radius.circular(own ? 20 : 6),
        bottomEnd: Radius.circular(own ? 6 : 20),
      ).resolve(Directionality.of(context)),
      child: InkWell(
        onLongPress: onLongPress,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.md,
            Space.sm,
            Space.md,
            Space.sm,
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: ink),
            child: child,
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
              520,
              constraints.maxWidth *
                  (SadaLayout.stacksForLargeText(context, at: 16) ? .98 : .93),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs / 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: own
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (own && action != null) action!,
                    Flexible(child: bubble),
                    if (!own && action != null) action!,
                  ],
                ),
                if (footer case final content?)
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: !own && action != null ? Space.xs : 0,
                      end: own && action != null ? Space.xs : 0,
                      top: Space.xs,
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
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.medium,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: onTap != null ? Space.xxxxl : 0),
        child: Container(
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurface,
            ),
          ),
        ),
      ),
    ),
  );
}
