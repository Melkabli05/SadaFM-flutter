import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class LiveConversation extends StatefulWidget {
  const LiveConversation({
    required this.voice,
    required this.room,
    required this.myId,
    super.key,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String myId;
  @override
  State<LiveConversation> createState() => _ConversationState();
}

class _ConversationState extends State<LiveConversation> {
  late final text = TextEditingController(text: widget.voice.draft);
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final draft = text.text;
    if (draft.trim().isEmpty || draft.trim().length > 500) return;
    final voice = widget.voice;
    final ok = await voice.perform((id) => voice.api.comment(id, draft.trim()));
    if (ok && voice.draft == draft) {
      voice.draft = '';
      if (mounted) setState(text.clear);
    }
  }

  Future<void> editTopic(BuildContext context, String? current) async {
    final topic = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _ChatTopicSheet(current: current),
    );
    if (topic == null || !mounted) return;
    final voice = widget.voice;
    await voice.perform(
      (id) => topic.isEmpty
          ? voice.api.clearChatTopic(id)
          : voice.api.pinChatTopic(id, topic),
    );
  }

  Future<void> commentAction(
    BuildContext context,
    RoomMessage message,
    String action,
  ) async {
    final voice = widget.voice;
    if (action == 'delete') {
      final remove = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(dialogContext.l.deleteChatComment),
          content: Text(dialogContext.l.deleteChatCommentPrompt),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(dialogContext.l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(dialogContext.l.remove),
            ),
          ],
        ),
      );
      if (remove != true || !mounted) return;
      await voice.perform((id) => voice.api.deleteComment(id, message.id));
      return;
    }
    if (action == 'mute') {
      final mute = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(dialogContext.l.muteInRoomChat),
          content: Text(dialogContext.l.muteChatMemberPrompt),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(dialogContext.l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(dialogContext.l.mute),
            ),
          ],
        ),
      );
      if (mute != true || !mounted) return;
    }
    await voice.perform((id) async {
      switch (action) {
        case 'pin':
          await voice.api.pinComment(id, message.id, true);
        case 'unpin':
          await voice.api.pinComment(id, message.id, false);
        case 'mute':
          await voice.api.muteCommenter(id, message.author, true);
        case 'unmute':
          await voice.api.muteCommenter(id, message.author, false);
      }
    });
  }

  @override
  Widget build(BuildContext c) {
    final room = widget.room, voice = widget.voice;
    final enabled = voice.fresh && !voice.busy;
    final host = room.role == 'HOST';
    final names = {
      for (final p in [...room.speakers, ...room.audience]) p.id: p.name,
    };
    final reactions = {
      for (final item in room.snapshot['chat']['reactions'] as List)
        item['commentId'] as String: item,
    };
    final poll = room.poll;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (poll != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(poll['question'] as String, style: c.text.titleLarge),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final choice in ['A', 'B'])
                      ChoiceChip(
                        selected:
                            room.snapshot['engagement']['myPollVote'] == choice,
                        label: Text(
                          '${poll['option$choice']} · ${poll['count$choice']}',
                        ),
                        onSelected: enabled && poll['status'] == 'OPEN'
                            ? (v) => voice.perform(
                                (id) => voice.api.vote(
                                  id,
                                  poll['id'] as String,
                                  choice,
                                ),
                              )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        Text(c.l.roomComments, style: c.text.titleLarge),
        if (room.chatTopic != null || host)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.push_pin_outlined),
            title: Text(
              room.chatTopic ?? c.l.setChatTopic,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: room.chatTopic == null ? null : Text(c.l.pinnedChatTopic),
            trailing: host
                ? IconButton(
                    tooltip: room.chatTopic == null
                        ? c.l.setChatTopic
                        : c.l.editChatTopic,
                    onPressed: enabled
                        ? () => editTopic(c, room.chatTopic)
                        : null,
                    icon: const Icon(Icons.edit_outlined),
                  )
                : null,
          ),
        if (host && room.mutedCommenters.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(c.l.mutedChatMembers, style: c.text.titleMedium),
          ),
          for (final member in room.mutedCommenters)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(names[member] ?? c.l.participant),
              trailing: TextButton(
                onPressed: enabled
                    ? () => voice.perform(
                        (id) => voice.api.muteCommenter(id, member, false),
                      )
                    : null,
                child: Text(c.l.unmuteInRoomChat),
              ),
            ),
        ],
        if (room.messages.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(c.l.noComments),
          ),
        for (final m in room.messages)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              m.author == widget.myId
                  ? c.l.you
                  : names[m.author] ?? c.l.participant,
              style: c.text.labelLarge,
            ),
            subtitle: Text(m.type == 'GIF' ? 'GIF' : m.content),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: c.l.reaction,
                  onPressed: enabled && !room.chatMuted
                      ? () => voice.perform(
                          (id) => voice.api.react(
                            id,
                            m.id,
                            reactions[m.id]?['mine'] == 'HEART'
                                ? null
                                : 'HEART',
                          ),
                        )
                      : null,
                  icon: Icon(
                    reactions[m.id]?['mine'] == 'HEART'
                        ? Icons.favorite
                        : Icons.favorite_border,
                  ),
                ),
                if (host)
                  PopupMenuButton<String>(
                    tooltip: c.l.commentActions,
                    enabled: enabled,
                    onSelected: (action) => commentAction(c, m, action),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: m.pinned ? 'unpin' : 'pin',
                        child: Text(
                          m.pinned ? c.l.unpinChatComment : c.l.pinChatComment,
                        ),
                      ),
                      if (m.author != room.hostId)
                        PopupMenuItem(
                          value: room.mutedCommenters.contains(m.author)
                              ? 'unmute'
                              : 'mute',
                          child: Text(
                            room.mutedCommenters.contains(m.author)
                                ? c.l.unmuteInRoomChat
                                : c.l.muteInRoomChat,
                          ),
                        ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(c.l.deleteChatComment),
                      ),
                    ],
                  ),
              ],
            ),
            leading: m.pinned
                ? const Icon(Icons.push_pin_outlined, size: 18)
                : null,
          ),
        if (room.chatMuted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(c.l.chatPostingMuted),
          ),
        if (!room.chatMuted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: TextField(
              controller: text,
              maxLength: 500,
              minLines: 1,
              maxLines: 4,
              onChanged: (v) => setState(() => voice.draft = v),
              decoration: InputDecoration(
                labelText: c.l.write,
                suffixIcon: IconButton(
                  tooltip: c.l.send,
                  onPressed: enabled && text.text.trim().isNotEmpty
                      ? send
                      : null,
                  icon: const Icon(Icons.send),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ChatTopicSheet extends StatefulWidget {
  const _ChatTopicSheet({required this.current});
  final String? current;

  @override
  State<_ChatTopicSheet> createState() => _ChatTopicSheetState();
}

class _ChatTopicSheetState extends State<_ChatTopicSheet> {
  late final text = TextEditingController(text: widget.current ?? '');

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      16,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 16,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.current == null
              ? context.l.setChatTopic
              : context.l.editChatTopic,
          style: context.text.titleLarge,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('room-chat-topic'),
          autofocus: true,
          controller: text,
          maxLength: 200,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: context.l.chatTopic),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: text.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, text.text.trim()),
          child: Text(context.l.save),
        ),
        if (widget.current != null)
          TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(context.l.clearChatTopic),
          ),
      ],
    ),
  );
}
