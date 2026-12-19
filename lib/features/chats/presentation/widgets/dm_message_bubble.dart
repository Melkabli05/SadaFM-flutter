import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_bubble_frame.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_message_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_voice_note.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';

enum DmMessageAction {
  reply,
  copy,
  correct,
  edit,
  removeSelf,
  removeEveryone,
  report,
}

class DmMessageBubble extends StatefulWidget {
  const DmMessageBubble({
    required this.message,
    required this.own,
    required this.active,
    this.onAction,
    this.allowSwipeReply = true,
    this.onReplyTap,
    this.onReaction,
    this.selectedReaction,
    this.highlighted = false,
    this.connectedBefore = false,
    this.connectedAfter = false,
    this.seen = false,
    super.key,
  });
  final DmMessage message;
  final bool own, active, allowSwipeReply;
  final ValueChanged<DmMessageAction>? onAction;
  final VoidCallback? onReplyTap;
  final ValueChanged<String>? onReaction;
  final String? selectedReaction;
  final bool highlighted, connectedBefore, connectedAfter, seen;

  @override
  State<DmMessageBubble> createState() => _DmMessageBubbleState();
}

class _DmMessageBubbleState extends State<DmMessageBubble> {
  final menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final own = widget.own;
    final active = widget.active;
    final onAction = widget.onAction;
    final timestamp = DateFormat.Hm().format(message.createdAt.toLocal());
    final reply = message.reply;
    final gif = Uri.tryParse(message.mediaUrl ?? '');
    final allowedGif =
        gif != null &&
        gif.scheme == 'https' &&
        gif.userInfo.isEmpty &&
        [
          'media.klipy.com',
          'cdn.klipy.com',
          'static.klipy.com',
        ].contains(gif.host);
    final hasActions = !message.deleted && onAction != null;
    final hasGif = !message.deleted && message.kind == 'GIF' && allowedGif;
    final seen = widget.seen && own && active && !message.deleted;
    final time = [
      if (message.edited) context.l.dmEdited,
      timestamp,
      if (seen) context.l.dmSeen,
    ].join(' · ');
    final body = message.body ?? context.l.message;
    return ChatBubbleFrame(
      own: own,
      highlighted: widget.highlighted,
      connectedBefore: widget.connectedBefore,
      connectedAfter: widget.connectedAfter,
      transparentMedia: hasGif,
      onLongPress: hasActions ? menu.open : null,
      onSwipeReply:
          hasActions &&
              active &&
              widget.allowSwipeReply &&
              message.kind != 'VOICE_NOTE'
          ? () => onAction(DmMessageAction.reply)
          : null,
      action: hasActions
          ? ChatMessageActions<DmMessageAction>(
              key: ValueKey('dm-actions-${message.id}'),
              controller: menu,
              onReaction: active ? widget.onReaction : null,
              selectedReaction: widget.selectedReaction,
              onAction: onAction,
              items: [
                if (active)
                  (
                    value: DmMessageAction.reply,
                    label: context.l.reply,
                    icon: Icons.reply,
                  ),
                if (message.body != null)
                  (
                    value: DmMessageAction.copy,
                    label: context.l.dmCopy,
                    icon: Icons.copy,
                  ),
                if (active && !own && message.kind == 'TEXT')
                  (
                    value: DmMessageAction.correct,
                    label: context.l.dmCorrection,
                    icon: Icons.spellcheck,
                  ),
                if (active && own && message.kind == 'TEXT')
                  (
                    value: DmMessageAction.edit,
                    label: context.l.dmEdit,
                    icon: Icons.edit_outlined,
                  ),
                if (!own)
                  (
                    value: DmMessageAction.report,
                    label: context.l.dmReport,
                    icon: Icons.flag_outlined,
                  ),
                (
                  value: DmMessageAction.removeSelf,
                  label: context.l.dmDeleteForMe,
                  icon: Icons.delete_outline,
                ),
                if (own && active)
                  (
                    value: DmMessageAction.removeEveryone,
                    label: context.l.dmDeleteEveryone,
                    icon: Icons.delete_forever_outlined,
                  ),
              ],
            )
          : null,
      footer: !message.deleted && message.reactions.isNotEmpty
          ? Wrap(
              spacing: Space.xs,
              children: [
                for (final emoji
                    in message.reactions.map((r) => r.emoji).toSet())
                  Chip(
                    label: Text(
                      '$emoji ${message.reactions.where((r) => r.emoji == emoji).length}',
                    ),
                  ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!message.deleted && reply != null) ...[
            ChatReplyQuote(
              text: reply.deleted
                  ? context.l.dmDeleted
                  : reply.snippet ?? context.l.message,
              onTap: reply.deleted ? null : widget.onReplyTap,
            ),
            const SizedBox(height: Space.xs),
          ],
          if (message.deleted)
            Text(
              context.l.dmDeleted,
              style: const TextStyle(fontStyle: FontStyle.italic),
            )
          else if (message.invitation case final invite?)
            _InvitationCard(invitation: invite)
          else if (hasGif)
            ClipRRect(
              borderRadius: BorderRadius.circular(Space.sm),
              child: Image.network(
                gif.toString(),
                width: 180,
                fit: BoxFit.contain,
                semanticLabel: context.l.gif,
                errorBuilder: (_, _, _) => Text(context.l.gif),
              ),
            )
          else if (message.kind == 'VOICE_NOTE')
            DmVoiceMessage(message)
          else if (message.kind == 'CORRECTION') ...[
            Text(context.l.dmCorrection, style: context.text.labelMedium),
            if (message.body case final original?)
              Text(
                original,
                style: const TextStyle(decoration: TextDecoration.lineThrough),
              ),
            if (message.correctedBody case final corrected?) Text(corrected),
          ] else
            Text(
              body,
              semanticsLabel: widget.connectedAfter && !seen
                  ? '$body, $time'
                  : null,
              textDirection: Bidi.detectRtlDirectionality(body)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            ),
          if (!widget.connectedAfter || seen) ...[
            const SizedBox(height: Space.xs),
            Text(time, style: context.text.labelSmall),
          ],
        ],
      ),
    );
  }
}

/// Uses the same live directory feed as Rooms and Alerts. No per-card requests,
/// unknown availability never enables a Join action.
class _InvitationCard extends ConsumerWidget {
  const _InvitationCard({required this.invitation});
  final DmInvitation invitation;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(liveDirectoryProvider(null));
    final data = update.asData?.value;
    final ended = data?.closedRoomIds.contains(invitation.roomId) == true;
    final live =
        !update.isLoading &&
        !update.hasError &&
        !ended &&
        data?.rooms.any((room) => room.id == invitation.roomId) == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l.dmRoomInvite, style: context.text.labelLarge),
        const SizedBox(height: Space.xs),
        Text(invitation.title),
        Text(
          ended
              ? context.l.roomEnded
              : live
              ? context.l.alertLiveNow
              : context.l.dmAvailabilityUnknown,
        ),
        if (live)
          FilledButton.tonal(
            style: context.tonalActionStyle,
            onPressed: () =>
                context.push('/room/${Uri.encodeComponent(invitation.roomId)}'),
            child: Text(context.l.join),
          ),
      ],
    );
  }
}
