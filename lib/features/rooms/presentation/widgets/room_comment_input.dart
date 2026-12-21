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
    this.attachmentAction,
    this.inDock = false,
    super.key,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSend;
  final FocusNode? focusNode;
  final Widget? attachmentAction;
  final bool inDock;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, draft, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Semantics(
                label: context.l.roomWriteComment,
                child: TextField(
                  key: fieldKey,
                  controller: controller,
                  focusNode: focusNode,
                  maxLength: roomCommentLimit,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  textAlignVertical: TextAlignVertical.center,
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    hintText: context.l.roomWriteComment,
                    fillColor: inDock ? context.colors.surface : null,
                    enabledBorder: inDock
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              SadaRadii.extraLarge,
                            ),
                            borderSide: BorderSide.none,
                          )
                        : null,
                    focusedBorder: inDock
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              SadaRadii.extraLarge,
                            ),
                            borderSide: BorderSide(
                              color: context.colors.primary,
                              width: 2,
                            ),
                          )
                        : null,
                    constraints: const BoxConstraints(minHeight: Space.xxxxl),
                    suffixIcon: attachmentAction,
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: Space.xxxxl,
                      minHeight: Space.xxxxl,
                    ),
                    counterText: draft.text.characters.length < 450 ? '' : null,
                    isDense: true,
                  ),
                ),
              ),
            ),
            if (!inDock || draft.text.trim().isNotEmpty) ...[
              const SizedBox(width: Space.xs),
              IconButton(
                key: const ValueKey('room-send-comment'),
                tooltip: context.l.roomSendComment,
                onPressed: draft.text.trim().isEmpty ? null : onSend,
                icon: const Icon(Icons.arrow_upward),
                style: IconButton.styleFrom(
                  foregroundColor: context.colors.primary,
                  minimumSize: const Size.square(Space.xxxxl),
                ),
              ),
            ],
          ],
        ),
      );
}
