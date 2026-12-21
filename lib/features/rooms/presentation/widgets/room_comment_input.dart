import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAdaptiveTextSelectionToolbar, GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';

const roomCommentLimit = 500;

/// Use the platform convention on the feed, not on reply/GIF/mention controls.
/// Flutter's on-drag mode responds to a finger drag, not a jump to a comment.
ScrollViewKeyboardDismissBehavior roomCommentKeyboardDismissBehavior(
  BuildContext context,
) => usesCupertinoRoomControls(context)
    ? ScrollViewKeyboardDismissBehavior.onDrag
    : ScrollViewKeyboardDismissBehavior.manual;

Widget _roomSelectionMenu(BuildContext context, EditableTextState field) {
  if (SystemContextMenu.isSupportedByField(field)) {
    return SystemContextMenu.editableText(editableTextState: field);
  }
  if (usesCupertinoRoomControls(context)) {
    // The toolbar is an overlay: scope the matching Cupertino package's
    // locale here so its fallback labels work in Arabic and French as well.
    return Localizations.override(
      context: context,
      delegates: const [GlobalCupertinoLocalizations.delegate],
      child: CupertinoAdaptiveTextSelectionToolbar.editableText(
        editableTextState: field,
      ),
    );
  }
  return AdaptiveTextSelectionToolbar.editableText(editableTextState: field);
}

/// Shared text entry. The caller owns the draft and how it is sent.
class RoomCommentInput extends StatelessWidget {
  const RoomCommentInput({
    required this.fieldKey,
    required this.controller,
    this.onChanged,
    required this.onSend,
    this.focusNode,
    this.attachmentAction,
    this.reactionAction,
    this.inDock = false,
    this.showSend = true,
    this.disabledReason,
    this.compact = false,
    this.showKeyboardDismiss = false,
    super.key,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSend;
  final FocusNode? focusNode;
  final Widget? attachmentAction, reactionAction;
  final bool inDock, compact, showKeyboardDismiss, showSend;
  final String? disabledReason;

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
                  enabled: disabledReason == null,
                  maxLength: roomCommentLimit,
                  minLines: 1,
                  maxLines: compact ? 2 : 3,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  textAlignVertical: TextAlignVertical.center,
                  style: inDock
                      ? context.text.bodyMedium?.copyWith(
                          fontSize: usesCupertinoRoomControls(context)
                              ? 15
                              : 14,
                        )
                      : null,
                  onChanged: onChanged,
                  contextMenuBuilder: _roomSelectionMenu,
                  decoration: InputDecoration(
                    hintText: disabledReason ?? context.l.roomWriteComment,
                    hintMaxLines: 1,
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
                    prefixIcon: attachmentAction,
                    suffixIcon: reactionAction,
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: Space.xxxxl,
                      minHeight: Space.xxxxl,
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: Space.xxxxl,
                      minHeight: Space.xxxxl,
                    ),
                    counterText: draft.text.characters.length < 450 ? '' : null,
                    isDense: true,
                    contentPadding: inDock
                        ? EdgeInsetsDirectional.fromSTEB(
                            attachmentAction == null ? 12 : 8,
                            8,
                            6,
                            8,
                          )
                        : null,
                  ),
                ),
              ),
            ),
            if (showSend && (!inDock || draft.text.trim().isNotEmpty)) ...[
              const SizedBox(width: Space.xs),
              RoomCommentSendButton(
                onSend: draft.text.trim().isEmpty ? null : onSend,
              ),
            ],
            if (showKeyboardDismiss) const RoomHideKeyboardButton(),
          ],
        ),
      );
}

/// GIFs keep a direct shortcut except when the narrow dock needs to share it
/// with the keyboard action. Mentions are triggered exclusively by typing @.
class RoomCommentTools extends StatelessWidget {
  const RoomCommentTools({
    required this.onOpenGif,
    this.offerKeyboardDismiss = false,
    this.additionalActions = const [],
    super.key,
  });

  final VoidCallback onOpenGif;
  final bool offerKeyboardDismiss;
  final List<SadaMenuAction> additionalActions;

  @override
  Widget build(BuildContext context) {
    if (!offerKeyboardDismiss && additionalActions.isEmpty) {
      return IconButton(
        key: const ValueKey('room-comment-gif'),
        tooltip: context.l.openGifs,
        onPressed: onOpenGif,
        icon: const Icon(Icons.gif_box_outlined, size: 18),
        constraints: const BoxConstraints.tightFor(
          width: Space.xxxxl,
          height: Space.xxxxl,
        ),
      );
    }
    return SadaContextMenu(
      key: const ValueKey('room-comment-tools'),
      tooltip: additionalActions.isEmpty
          ? context.l.roomCommentTools
          : context.l.moreActions,
      icon: Icons.more_horiz_rounded,
      alignToStart: true,
      items: [
        SadaMenuAction(
          label: context.l.openGifs,
          icon: Icons.gif_box_outlined,
          onPressed: onOpenGif,
        ),
        if (offerKeyboardDismiss)
          SadaMenuAction(
            label: context.l.roomHideKeyboard,
            icon: Icons.keyboard_hide_outlined,
            onPressed: dismissRoomKeyboard,
          ),
        ...additionalActions,
      ],
    );
  }
}

/// Shared tactile Send action with a 48dp touch target.
class RoomCommentSendButton extends StatelessWidget {
  const RoomCommentSendButton({required this.onSend, super.key});

  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    void send() {
      HapticFeedback.lightImpact();
      onSend!();
    }

    if (usesCupertinoRoomControls(context)) {
      return RoomCupertinoDockButton(
        key: const ValueKey('room-send-comment'),
        label: context.l.roomSendComment,
        icon: Icons.arrow_upward_rounded,
        onPressed: onSend == null ? null : send,
        foreground: colors.onPrimary,
        background: onSend == null
            ? colors.surfaceContainerHigh
            : colors.primary,
      );
    }
    return IconButton.filled(
      key: const ValueKey('room-send-comment'),
      tooltip: context.l.roomSendComment,
      style: IconButton.styleFrom(
        minimumSize: roomDockButtonSize,
        fixedSize: roomDockButtonSize,
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.padded,
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ).copyWith(shape: SadaShapes.press(context, rest: SadaShapes.extraLarge)),
      icon: const Icon(Icons.arrow_upward_rounded, size: 18),
      onPressed: onSend == null ? null : send,
    );
  }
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
        const SingleActivator(LogicalKeyboardKey.escape): dismissRoomKeyboard,
      },
      child: Semantics(
        label: context.l.roomComments,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: compact ? 84 : double.infinity,
          ),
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
      color: context.colors.primaryContainer,
      borderRadius: const BorderRadiusDirectional.only(
        topStart: Radius.circular(SadaRadii.extraLarge),
        topEnd: Radius.circular(SadaRadii.extraLarge),
        bottomStart: Radius.circular(SadaRadii.small),
        bottomEnd: Radius.circular(SadaRadii.extraLarge),
      ),
    ),
    child: Row(
      spacing: Space.xs,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.reply_rounded,
            color: context.colors.onPrimaryContainer,
            size: 18,
          ),
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              context.l.replyingTo(preview),
              maxLines: compact ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onPrimaryContainer,
                fontWeight: FontWeight.w500,
              ),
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

/// Release editing focus and explicitly ask the platform to hide its IME.
/// The caller keeps its draft, selection and room route.
void dismissRoomKeyboard() {
  FocusManager.instance.primaryFocus?.unfocus();
  unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
}

/// A background tap is a shortcut, not a blanket pointer-down handler:
/// scrolling, long presses and descendant controls keep their own gestures.
class RoomKeyboardOutsideTap extends StatelessWidget {
  const RoomKeyboardOutsideTap({
    required this.enabled,
    required this.child,
    this.editorFocus,
    super.key,
  });

  final bool enabled;
  final Widget child;
  final FocusNode? editorFocus;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onTap: enabled
        ? () {
            if (editorFocus?.hasFocus ?? true) dismissRoomKeyboard();
          }
        : null,
    child: child,
  );
}

class RoomHideKeyboardButton extends StatelessWidget {
  const RoomHideKeyboardButton({super.key});

  @override
  Widget build(BuildContext context) {
    final label = context.l.roomHideKeyboard;
    const icon = Icons.keyboard_hide_outlined;
    const buttonKey = ValueKey('room-hide-keyboard');
    if (usesCupertinoRoomControls(context)) {
      return RoomCupertinoDockButton(
        key: buttonKey,
        label: label,
        icon: icon,
        foreground: context.colors.onSurfaceVariant,
        onPressed: dismissRoomKeyboard,
      );
    }
    return IconButton(
      key: buttonKey,
      tooltip: label,
      constraints: const BoxConstraints.tightFor(
        width: Space.xxxxl,
        height: Space.xxxxl,
      ),
      onPressed: dismissRoomKeyboard,
      icon: const Icon(icon),
    );
  }
}
