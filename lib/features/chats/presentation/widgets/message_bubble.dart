import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_bubble_frame.dart';

enum _MessageAction { copy, reply }

class MessageBubble extends StatefulWidget {
  const MessageBubble({required this.m, this.onReply, super.key});
  final ChatMessage m;
  final VoidCallback? onReply;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  final menu = GlobalKey<PopupMenuButtonState<_MessageAction>>();

  @override
  Widget build(BuildContext context) {
    final message = widget.m;
    return ChatBubbleFrame(
      own: message.mine,
      onLongPress: () => menu.currentState?.showButtonMenu(),
      action: PopupMenuButton<_MessageAction>(
        key: menu,
        tooltip: context.l.moreActions,
        icon: const Icon(Icons.more_horiz),
        onSelected: (action) {
          switch (action) {
            case _MessageAction.copy:
              Clipboard.setData(ClipboardData(text: message.text));
            case _MessageAction.reply:
              widget.onReply?.call();
          }
        },
        itemBuilder: (context) => [
          if (widget.onReply != null)
            PopupMenuItem(
              value: _MessageAction.reply,
              child: Text(context.l.reply),
            ),
          PopupMenuItem(
            value: _MessageAction.copy,
            child: Text(context.l.dmCopy),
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
            textDirection: Bidi.detectRtlDirectionality(message.text)
                ? TextDirection.rtl
                : TextDirection.ltr,
          ),
          if (message.createdAt case final time?) ...[
            const SizedBox(height: Space.xs),
            Text(
              DateFormat.Hm().format(time.toLocal()),
              style: context.text.labelSmall,
            ),
          ],
        ],
      ),
    );
  }
}
