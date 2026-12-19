import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_bubble_frame.dart';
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
  react,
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
    this.onReplyTap,
    this.highlighted = false,
    super.key,
  });
  final DmMessage message;
  final bool own, active;
  final ValueChanged<DmMessageAction>? onAction;
  final VoidCallback? onReplyTap;
  final bool highlighted;

  @override
  State<DmMessageBubble> createState() => _DmMessageBubbleState();
}

class _DmMessageBubbleState extends State<DmMessageBubble> {
  final menu = GlobalKey<PopupMenuButtonState<DmMessageAction>>();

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
    return ChatBubbleFrame(
      own: own,
      highlighted: widget.highlighted,
      onLongPress: hasActions
          ? () => menu.currentState?.showButtonMenu()
          : null,
      action: hasActions
          ? KeyedSubtree(
              key: ValueKey('dm-actions-${message.id}'),
              child: PopupMenuButton<DmMessageAction>(
                key: menu,
                tooltip: context.l.moreActions,
                icon: const Icon(Icons.more_horiz),
                onSelected: onAction,
                itemBuilder: (context) => [
                  if (active)
                    PopupMenuItem(
                      value: DmMessageAction.reply,
                      child: Text(context.l.reply),
                    ),
                  if (message.body != null)
                    PopupMenuItem(
                      value: DmMessageAction.copy,
                      child: Text(context.l.dmCopy),
                    ),
                  if (active)
                    PopupMenuItem(
                      value: DmMessageAction.react,
                      child: Text(context.l.dmReact),
                    ),
                  if (active && !own && message.kind == 'TEXT')
                    PopupMenuItem(
                      value: DmMessageAction.correct,
                      child: Text(context.l.dmCorrection),
                    ),
                  if (active && own && message.kind == 'TEXT')
                    PopupMenuItem(
                      value: DmMessageAction.edit,
                      child: Text(context.l.dmEdit),
                    ),
                  PopupMenuItem(
                    value: DmMessageAction.removeSelf,
                    child: Text(context.l.dmDeleteForMe),
                  ),
                  if (own && active)
                    PopupMenuItem(
                      value: DmMessageAction.removeEveryone,
                      child: Text(context.l.dmDeleteEveryone),
                    ),
                  if (!own)
                    PopupMenuItem(
                      value: DmMessageAction.report,
                      child: Text(context.l.dmReport),
                    ),
                ],
              ),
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
          else if (message.kind == 'GIF' && allowedGif)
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
              message.body ?? context.l.message,
              textDirection:
                  Bidi.detectRtlDirectionality(
                    message.body ?? context.l.message,
                  )
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            ),
          const SizedBox(height: Space.xs),
          Text(
            message.edited ? '${context.l.dmEdited} · $timestamp' : timestamp,
            style: context.text.labelSmall,
          ),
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
