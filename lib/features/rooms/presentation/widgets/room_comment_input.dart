import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

const roomCommentLimit = 500;

/// Shared text entry. The caller owns the draft and how it is sent.
class RoomCommentInput extends StatelessWidget {
  const RoomCommentInput({
    required this.fieldKey,
    required this.controller,
    required this.onChanged,
    required this.onSend,
    this.focusNode,
    this.leading,
    super.key,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSend;
  final FocusNode? focusNode;
  final Widget? leading;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, draft, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ?leading,
            Expanded(
              child: TextField(
                key: fieldKey,
                controller: controller,
                focusNode: focusNode,
                maxLength: roomCommentLimit,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                onChanged: onChanged,
                decoration: InputDecoration(
                  labelText: context.l.roomWriteComment,
                  counterText: draft.text.characters.length < 450 ? '' : null,
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: Space.xs),
            IconButton.filled(
              key: const ValueKey('room-send-comment'),
              tooltip: context.l.roomSendComment,
              onPressed: draft.text.trim().isEmpty ? null : onSend,
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      );
}
