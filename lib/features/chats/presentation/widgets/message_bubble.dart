import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_bubble_frame.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_correction_card.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_reaction_overlay.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_room_share_card.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.m,
    this.onReply,
    this.onReact,
    this.onEdit,
    this.onCorrect,
    this.onDelete,
    this.onDeleteForMe,
    this.onReport,
    this.onJoinRoom,
    this.onReplyTap,
    this.onAcceptCorrection,
    this.onDismissCorrection,
    this.highlighted = false,
    this.connectedBefore = false,
    this.connectedAfter = false,
    super.key,
  });

  final ChatMessage m;
  final VoidCallback? onReply;
  final ValueChanged<String>? onReact;
  final VoidCallback? onEdit;
  final VoidCallback? onCorrect;
  final VoidCallback? onDelete;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onReport;
  final ValueChanged<ChatRoomShare>? onJoinRoom;
  final VoidCallback? onReplyTap;
  final VoidCallback? onAcceptCorrection;
  final VoidCallback? onDismissCorrection;
  final bool highlighted;
  final bool connectedBefore;
  final bool connectedAfter;

  static const _emojis = ['👍', '❤️', '😂', '😮', '😢', '🔥', '🙏', '👏', '😊'];

  Future<void> _openReactionOverlay(BuildContext context) async {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return;
    final bubbleRect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
    final isInvite = m.roomShare != null && !m.deleted;
    HapticFeedback.mediumImpact();

    await showChatReactionOverlay(
      context: context,
      bubbleRect: bubbleRect,
      own: m.mine,
      emojis: _emojis,
      selectedReaction: m.reaction,
      bubblePreview: IgnorePointer(
        child: _BubbleContent(
          message: m,
          connectedBefore: connectedBefore,
          connectedAfter: connectedAfter,
          highlighted: false,
        ),
      ),
      onReact: onReact == null
          ? null
          : (emoji) {
              HapticFeedback.selectionClick();
              onReact!(emoji);
            },
      primaryActions: [
        if (onReply case final reply?)
          (
            label: context.l.reply,
            icon: Icons.reply,
            color: null,
            onTap: reply,
          ),
        (
          label: context.l.dmCopy,
          icon: Icons.copy_outlined,
          color: null,
          onTap: () => Clipboard.setData(ClipboardData(text: m.text)),
        ),
        if (onCorrect != null && !m.mine)
          (
            label: context.l.dmCorrection,
            icon: Icons.spellcheck,
            color: context.colors.tertiary,
            onTap: onCorrect!,
          ),
      ],
      secondaryActions: [
        if (onEdit != null && m.mine && !isInvite)
          (
            label: context.l.dmEdit,
            icon: Icons.edit_outlined,
            color: null,
            onTap: onEdit!,
          ),
        if (onReport != null && !m.mine)
          (
            label: context.l.dmReport,
            icon: Icons.flag_outlined,
            color: null,
            onTap: onReport!,
          ),
        if (onDeleteForMe != null && !m.mine)
          (
            label: context.l.dmDeleteForMe,
            icon: Icons.delete_outline,
            color: context.colors.error,
            onTap: onDeleteForMe!,
          ),
        if (onDelete != null && m.mine)
          (
            label: context.l.dmDeleteEveryone,
            icon: Icons.delete_outline,
            color: context.colors.error,
            onTap: onDelete!,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = m;
    final hasActions = !message.deleted;
    final isInvite = message.roomShare != null && !message.deleted;

    final a11yActions = hasActions
        ? <CustomSemanticsAction, VoidCallback>{
            CustomSemanticsAction(label: context.l.reply): ?onReply,
            if (onReact != null)
              CustomSemanticsAction(label: '${context.l.dmReact}: ❤️'): () =>
                  onReact!('❤️'),
            CustomSemanticsAction(label: context.l.dmCopy): () =>
                Clipboard.setData(ClipboardData(text: message.text)),
            if (onCorrect != null && !message.mine)
              CustomSemanticsAction(label: context.l.dmCorrection): onCorrect!,
            if (onEdit != null && message.mine && !isInvite)
              CustomSemanticsAction(label: context.l.dmEdit): onEdit!,
            if (onReport != null && !message.mine)
              CustomSemanticsAction(label: context.l.dmReport): onReport!,
            if (onDeleteForMe != null && !message.mine)
              CustomSemanticsAction(label: context.l.dmDeleteForMe):
                  onDeleteForMe!,
            if (onDelete != null && message.mine)
              CustomSemanticsAction(label: context.l.dmDeleteEveryone):
                  onDelete!,
          }
        : null;

    return _BubbleContent(
      message: message,
      highlighted: highlighted,
      connectedBefore: connectedBefore,
      connectedAfter: connectedAfter,
      customSemanticsActions: a11yActions,
      onLongPress: hasActions ? () => _openReactionOverlay(context) : null,
      onDoubleTap: hasActions && onReact != null
          ? () {
              HapticFeedback.selectionClick();
              onReact!('❤️');
            }
          : null,
      onSwipeReply: hasActions ? onReply : null,
      onReact: onReact,
      onJoinRoom: onJoinRoom,
      onReplyTap: onReplyTap,
      onAcceptCorrection: onAcceptCorrection,
      onDismissCorrection: onDismissCorrection,
    );
  }
}

class _BubbleContent extends StatelessWidget {
  const _BubbleContent({
    required this.message,
    required this.highlighted,
    required this.connectedBefore,
    required this.connectedAfter,
    this.customSemanticsActions,
    this.onLongPress,
    this.onDoubleTap,
    this.onSwipeReply,
    this.onReact,
    this.onJoinRoom,
    this.onReplyTap,
    this.onAcceptCorrection,
    this.onDismissCorrection,
  });

  final ChatMessage message;
  final bool highlighted;
  final bool connectedBefore;
  final bool connectedAfter;
  final Map<CustomSemanticsAction, VoidCallback>? customSemanticsActions;
  final VoidCallback? onLongPress;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onSwipeReply;
  final ValueChanged<String>? onReact;
  final ValueChanged<ChatRoomShare>? onJoinRoom;
  final VoidCallback? onReplyTap;
  final VoidCallback? onAcceptCorrection;
  final VoidCallback? onDismissCorrection;

  @override
  Widget build(BuildContext context) {
    final createdAt = message.createdAt;
    final timestamp = createdAt == null
        ? null
        : DateFormat.Hm().format(createdAt.toLocal());
    final roomShare = message.roomShare;
    final isInvite = roomShare != null && !message.deleted;
    final metaParts = [
      if (message.edited && !message.deleted) context.l.dmEdited,
      ?timestamp,
    ];
    final metaText = metaParts.join(' · ');

    return ChatBubbleFrame(
      own: message.mine,
      highlighted: highlighted,
      connectedBefore: connectedBefore,
      connectedAfter: connectedAfter,
      transparentMedia: isInvite,
      maxBubbleWidth:
          isInvite && !SadaLayout.stacksForLargeText(context, at: 16)
          ? 284
          : 520,
      onLongPress: onLongPress,
      onDoubleTap: onDoubleTap,
      onSwipeReply: onSwipeReply,
      customSemanticsActions: customSemanticsActions,
      footer: message.reaction == null
          ? null
          : Semantics(
              button: onReact != null,
              label: '${context.l.dmReact}: ${message.reaction}',
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onReact == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onReact!(message.reaction!);
                      },
                child: AnimatedScale(
                  scale: 1,
                  duration: const Duration(milliseconds: 220),
                  curve: chatFastSpatialCurve,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: context.colors.primaryContainer,
                      shape: const StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.sm,
                        vertical: 2,
                      ),
                      child: Text(
                        message.reaction!,
                        style: context.text.bodyMedium,
                      ),
                    ),
                  ),
                ),
              ),
            ),
      child: message.deleted
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.xs,
              children: [
                Icon(
                  Icons.block,
                  size: 16,
                  color: context.colors.onSurfaceVariant,
                ),
                Text(
                  context.l.dmDeleted,
                  style: context.text.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.reply case final quote?) ...[
                  GestureDetector(
                    onTap: onReplyTap,
                    child: ChatReplyQuote(text: quote),
                  ),
                  const SizedBox(height: Space.xs),
                ],
                if (isInvite)
                  ChatRoomShareCard(
                    share: roomShare,
                    onJoin: onJoinRoom == null
                        ? null
                        : () => onJoinRoom!(roomShare),
                  )
                else
                  Text(
                    message.text,
                    semanticsLabel: connectedAfter && timestamp != null
                        ? '${message.text}, $timestamp'
                        : null,
                    textDirection: Bidi.detectRtlDirectionality(message.text)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                if (message.correction case final correction?) ...[
                  const SizedBox(height: Space.xs),
                  ChatCorrectionCard(
                    original: message.correctionOriginal ?? message.text,
                    corrected: correction,
                    tip: message.correctionTip,
                    status: switch (message.correctionStatus) {
                      'accepted' => CorrectionStatus.accepted,
                      'dismissed' => CorrectionStatus.dismissed,
                      _ => CorrectionStatus.pending,
                    },
                    onAccept: onAcceptCorrection,
                    onDismiss: onDismissCorrection,
                  ),
                ],
                if (metaText.isNotEmpty && !connectedAfter && !isInvite) ...[
                  const SizedBox(height: Space.xs),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Text(
                          metaText,
                          style: context.text.labelSmall?.copyWith(
                            color: message.mine
                                ? context.colors.onPrimaryContainer.withValues(
                                    alpha: 0.78,
                                  )
                                : context.colors.onSurfaceVariant,
                          ),
                        ),
                        if (message.mine)
                          Icon(
                            message.seen ? Icons.done_all : Icons.done,
                            size: 14,
                            semanticLabel: message.seen
                                ? context.l.dmSeen
                                : null,
                            color: message.seen
                                ? context.colors.primary
                                : context.colors.onPrimaryContainer.withValues(
                                    alpha: 0.78,
                                  ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
