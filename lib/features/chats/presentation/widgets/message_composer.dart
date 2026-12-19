import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    required this.draft,
    required this.replying,
    required this.onCancelReply,
    required this.onSend,
    super.key,
  });

  final TextEditingController draft;
  final ChatMessage? replying;
  final VoidCallback onCancelReply, onSend;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLow,
    child: Padding(
      padding: const EdgeInsets.all(Space.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (replying case final message?)
            ChatReplyBanner(
              title: context.l.reply,
              preview: message.text,
              onCancel: onCancelReply,
            ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: draft,
            builder: (_, value, _) => ChatComposerInput(
              controller: draft,
              hint: context.l.write,
              maxLength: chatTextLimit,
              onSend: value.text.trim().isEmpty ? null : onSend,
            ),
          ),
        ],
      ),
    ),
  );
}
