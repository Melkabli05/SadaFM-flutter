import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:sadafm_mobile/features/chats/models/message.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.m, this.onReply});
  final ChatMessage m;
  final VoidCallback? onReply;
  @override
  Widget build(BuildContext context) => Align(
    alignment: m.mine
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    child: Container(
      constraints: BoxConstraints(
        maxWidth: (MediaQuery.sizeOf(context).width * .78)
            .clamp(0.0, 480.0)
            .toDouble(),
      ),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: m.mine
            ? context.colors.primaryContainer
            : context.colors.surfaceContainer,
        borderRadius: BorderRadiusDirectional.only(
          topStart: const Radius.circular(20),
          topEnd: const Radius.circular(20),
          bottomStart: Radius.circular(m.mine ? 20 : 5),
          bottomEnd: Radius.circular(m.mine ? 5 : 20),
        ),
      ),
      child: GestureDetector(
        onLongPress: () => showModalBottomSheet<void>(
          context: context,
          builder: (c) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.copy),
                  title: Text(c.l.copyMessage),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: m.text));
                    Navigator.pop(c);
                  },
                ),
                if (onReply != null)
                  ListTile(
                    leading: const Icon(Icons.reply),
                    title: Text(c.l.reply),
                    onTap: () {
                      Navigator.pop(c);
                      onReply?.call();
                    },
                  ),
              ],
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.reply != null)
              Text(
                m.reply!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium,
              ),
            Text(
              m.text,
              textDirection: Bidi.detectRtlDirectionality(m.text)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: TextStyle(
                color: m.mine
                    ? context.colors.onPrimaryContainer
                    : context.colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
