import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    super.key,
    required this.draft,
    required this.replying,
    required this.onCancelReply,
    required this.onSend,
  });
  final TextEditingController draft;
  final ChatMessage? replying;
  final VoidCallback onCancelReply, onSend;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (replying != null)
          ListTile(
            leading: const Icon(Icons.reply),
            title: Text(
              replying!.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: context.l.cancel,
              onPressed: onCancelReply,
              icon: const Icon(Icons.close),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: draft,
                minLines: 1,
                maxLines: 4,
                maxLength: 4000,
                decoration: InputDecoration(
                  hintText: context.l.write,
                  counterText: '',
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: draft,
              builder: (c, v, _) => IconButton.filled(
                tooltip: c.l.send,
                onPressed: v.text.trim().isEmpty ? null : onSend,
                icon: const Icon(Icons.send),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
