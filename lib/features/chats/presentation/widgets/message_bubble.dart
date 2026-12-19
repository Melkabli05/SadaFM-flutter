import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_bubble_frame.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_message_actions.dart';

enum _MessageAction { copy, reply }

class MessageBubble extends StatefulWidget {
  const MessageBubble({
    required this.m,
    this.onReply,
    this.connectedBefore = false,
    this.connectedAfter = false,
    super.key,
  });
  final ChatMessage m;
  final VoidCallback? onReply;
  final bool connectedBefore, connectedAfter;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  final menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final message = widget.m;
    final createdAt = message.createdAt;
    final time = createdAt == null
        ? null
        : DateFormat.Hm().format(createdAt.toLocal());
    return ChatBubbleFrame(
      own: message.mine,
      connectedBefore: widget.connectedBefore,
      connectedAfter: widget.connectedAfter,
      onLongPress: menu.open,
      onSwipeReply: widget.onReply,
      action: ChatMessageActions<_MessageAction>(
        controller: menu,
        onAction: (action) {
          switch (action) {
            case _MessageAction.copy:
              Clipboard.setData(ClipboardData(text: message.text));
            case _MessageAction.reply:
              widget.onReply?.call();
          }
        },
        items: [
          if (widget.onReply != null)
            (
              value: _MessageAction.reply,
              label: context.l.reply,
              icon: Icons.reply,
            ),
          (
            value: _MessageAction.copy,
            label: context.l.dmCopy,
            icon: Icons.copy,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.reply case final quote?) ...[
            ChatReplyQuote(text: quote),
            const SizedBox(height: Space.xs),
          ],
          Text(
            message.text,
            semanticsLabel: widget.connectedAfter && time != null
                ? '${message.text}, $time'
                : null,
            textDirection: Bidi.detectRtlDirectionality(message.text)
                ? TextDirection.rtl
                : TextDirection.ltr,
          ),
          if (time != null && !widget.connectedAfter) ...[
            const SizedBox(height: Space.xs),
            Text(time, style: context.text.labelSmall),
          ],
        ],
      ),
    );
  }
}
