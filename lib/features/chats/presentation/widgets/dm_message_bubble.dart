import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_bubble_frame.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_correction_card.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_message_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_voice_note.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_availability_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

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
    this.invitationScope,
    this.onPrioritizeInvitation,
    super.key,
  });
  final DmMessage message;
  final String? invitationScope;
  final ValueChanged<String>? onPrioritizeInvitation;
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
      accent: message.invitation != null && !message.deleted
          ? SadaAccent.coral
          : null,
      maxBubbleWidth:
          message.invitation != null &&
              !message.deleted &&
              !SadaLayout.stacksForLargeText(context, at: 16)
          ? 300
          : 520,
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
              actionColor: (action) => switch (action) {
                DmMessageAction.correct => context.colors.tertiary,
                DmMessageAction.removeSelf ||
                DmMessageAction.removeEveryone => context.colors.error,
                _ => null,
              },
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
      footer: !message.deleted
          ? SadaReactionFeedback(
              selected: widget.selectedReaction,
              builder: (context, scale) {
                final counts = <String, int>{};
                for (final entry in message.reactions) {
                  counts.update(
                    entry.emoji,
                    (count) => count + 1,
                    ifAbsent: () => 1,
                  );
                }
                if (counts.isEmpty) return const SizedBox.shrink();
                final react = active ? widget.onReaction : null;
                return Padding(
                  padding: const EdgeInsets.only(top: Space.xs),
                  child: Wrap(
                    spacing: Space.xs,
                    children: [
                      for (final entry in counts.entries)
                        SadaReactionChip(
                          key: ValueKey(entry.key),
                          emoji: entry.key,
                          count: entry.value,
                          selected: entry.key == widget.selectedReaction,
                          scale: scale,
                          onPressed: react == null
                              ? null
                              : () => react(entry.key),
                        ),
                    ],
                  ),
                );
              },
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
            _InvitationCard(
              invitation: invite,
              scope: widget.invitationScope,
              onPrioritize: widget.onPrioritizeInvitation,
            )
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
          else if (message.kind == 'CORRECTION' &&
              message.body != null &&
              message.correctedBody != null)
            ChatCorrectionCard(
              original: message.body!,
              corrected: message.correctedBody!,
              eventAt: message.createdAt,
            )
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

/// Room presence comes only from the shared exact-ID subscription. Unknown
/// and unavailable do not grant Join, and unavailable never reveals why.
class _InvitationCard extends ConsumerWidget {
  const _InvitationCard({
    required this.invitation,
    required this.scope,
    this.onPrioritize,
  });
  final DmInvitation invitation;
  final String? scope;
  final ValueChanged<String>? onPrioritize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomId = invitation.roomId.toLowerCase();
    final subscribed = scope != null && scope!.split(',').contains(roomId);
    final status = subscribed
        ? ref.watch(
            roomAvailabilityProvider(scope!).select(
              (state) =>
                  state.isLoading || state.hasError || state.asData == null
                  ? (live: null, loading: state.isLoading)
                  : (
                      live: state.asData!.value.contains(roomId),
                      loading: false,
                    ),
            ),
          )
        : (live: null, loading: false);
    final live = status.live;
    final ink = DefaultTextStyle.of(context).style.color;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xs,
      children: [
        Row(
          spacing: Space.xs,
          children: [
            Icon(Icons.headphones_outlined, size: 20, color: ink),
            Flexible(
              child: Text(
                context.l.dmRoomInvite,
                style: context.text.labelLarge?.copyWith(color: ink),
              ),
            ),
          ],
        ),
        Text(
          invitation.title,
          style: context.text.titleMedium?.copyWith(color: ink),
        ),
        Text(
          languageLabel(context, invitation.targetLanguage),
          style: context.text.bodySmall?.copyWith(color: ink),
        ),
        Text(
          live == true
              ? context.l.alertLiveNow
              : live == false
              ? context.l.roomUnavailable
              : context.l.dmAvailabilityUnknown,
          style: context.text.bodySmall?.copyWith(color: ink),
        ),
        if (live == true)
          FilledButton(
            onPressed: () =>
                context.push('/room/${Uri.encodeComponent(roomId)}'),
            child: Text(context.l.join),
          )
        else if (live == null &&
            !status.loading &&
            validAvailabilityRoomId(roomId) &&
            (subscribed || onPrioritize != null))
          TextButton(
            onPressed: () {
              if (subscribed) {
                ref.invalidate(roomAvailabilityProvider(scope!));
              } else {
                onPrioritize?.call(roomId);
              }
            },
            child: Text(context.l.alertCheckRoom),
          ),
      ],
    );
  }
}
