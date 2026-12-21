import 'package:flutter/services.dart';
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
    this.compact = false,
    super.key,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSend;
  final FocusNode? focusNode;
  final Widget? attachmentAction;
  final bool inDock, compact;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, draft, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: RoomCommentShortcuts(
                controller: controller,
                onSend: onSend,
                compact: compact,

                child: TextField(
                  key: fieldKey,
                  controller: controller,
                  focusNode: focusNode,
                  maxLength: roomCommentLimit,
                  minLines: 1,
                  maxLines: compact ? 2 : 3,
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

/// Enter adds a line. An explicit keyboard shortcut sends instead, without
/// submitting partially composed text from an input method.
class RoomCommentShortcuts extends StatelessWidget {
  const RoomCommentShortcuts({
    required this.controller,
    required this.onSend,
    required this.child,
    this.compact = false,
    super.key,
  });

  final TextEditingController controller;
  final VoidCallback? onSend;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    void send() {
      final draft = controller.value;
      final composing =
          draft.isComposingRangeValid && !draft.composing.isCollapsed;
      if (!composing && draft.text.trim().isNotEmpty) onSend?.call();
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): send,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): send,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            FocusManager.instance.primaryFocus?.unfocus(),
      },
      child: Semantics(
        label: context.l.roomComments,
        child: ConstrainedBox(
          constraints: compact
              ? const BoxConstraints(maxHeight: 84)
              : const BoxConstraints(),
          child: child,
        ),
      ),
    );
  }
}

/// Compact and dismissible without stealing the text field's draft.
class RoomCommentReplyBanner extends StatelessWidget {
  const RoomCommentReplyBanner({
    required this.preview,
    required this.onClear,
    this.compact = false,
    super.key,
  });

  final String preview;
  final VoidCallback? onClear;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsetsDirectional.only(start: Space.sm),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(SadaRadii.medium),
      border: BorderDirectional(
        start: BorderSide(color: context.colors.primary, width: 3),
      ),
    ),
    child: Row(
      spacing: Space.xs,
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              context.l.replyingTo(preview),
              maxLines: compact ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall,
            ),
          ),
        ),
        IconButton(
          tooltip: context.l.clearReply,
          onPressed: onClear,
          constraints: const BoxConstraints.tightFor(
            width: Space.xxxxl,
            height: Space.xxxxl,
          ),
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );
}
