import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

enum _CommentAction { pin, unpin, mute, unmute, delete }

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
  JoinedRoom get room => widget.room;
  LiveVoice get voice => widget.voice;

  Future<void> editTopic(BuildContext context, String? current) async {
    final topic = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _ChatTopicSheet(current: current),
    );
    if (topic == null || !mounted) return;
    await voice.perform(
      (id) => topic.isEmpty
          ? voice.api.clearChatTopic(id)
          : voice.api.pinChatTopic(id, topic),
    );
  }

  Future<void> commentAction(
    BuildContext context,
    RoomMessage message,
    _CommentAction action,
  ) async {
    switch (action) {
      case _CommentAction.delete:
        if (!await _confirmAction(
          context,
          title: context.l.deleteChatComment,
          prompt: context.l.deleteChatCommentPrompt,
          action: context.l.remove,
          isDestructive: true,
        )) {
          return;
        }
        await voice.perform((id) => voice.api.deleteComment(id, message.id));
      case _CommentAction.mute:
        if (!await _confirmAction(
          context,
          title: context.l.muteInRoomChat,
          prompt: context.l.muteChatMemberPrompt,
          action: context.l.mute,
        )) {
          return;
        }
        await voice.perform(
          (id) => voice.api.muteCommenter(id, message.author, true),
        );
      case _CommentAction.pin:
        await voice.perform((id) => voice.api.pinComment(id, message.id, true));
      case _CommentAction.unpin:
        await voice.perform(
          (id) => voice.api.pinComment(id, message.id, false),
        );
      case _CommentAction.unmute:
        await voice.perform(
          (id) => voice.api.muteCommenter(id, message.author, false),
        );
    }
  }

  Future<bool> _confirmAction(
    BuildContext context, {
    required String title,
    required String prompt,
    required String action,
    bool isDestructive = false,
  }) async {
    final confirmed = await confirmAction(
      context,
      title,
      description: prompt,
      action: action,
      isDestructive: isDestructive,
    );
    return confirmed && context.mounted;
  }

  @override
  Widget build(BuildContext context) {
    final canSendRoomActions = voice.fresh && !voice.busy;
    final isHost = room.role == 'HOST';
    final participantNames = {
      for (final participant in [...room.speakers, ...room.audience])
        participant.id: participant.name,
    };
    final reactionsByComment = {
      for (final reaction in room.snapshot['chat']['reactions'] as List)
        reaction['commentId'] as String: reaction,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (room.poll case final poll?)
          _buildPoll(context, poll, canSendRoomActions),
        const SizedBox(height: 20),
        Text(context.l.roomComments, style: context.text.titleLarge),
        if (room.chatTopic != null || isHost)
          _buildTopic(context, canSendRoomActions, isHost),
        ..._buildMutedCommenters(
          context,
          participantNames,
          canSendRoomActions,
          isHost,
        ),
        if (room.messages.isEmpty) _buildEmptyState(context),
        for (final message in room.messages)
          _buildComment(
            context,
            message,
            participantNames,
            reactionsByComment,
            canSendRoomActions,
            isHost,
          ),
      ],
    );
  }

  Widget _buildPoll(
    BuildContext context,
    Map<String, dynamic> poll,
    bool canSendRoomActions,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(poll['question'] as String, style: context.text.titleLarge),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final choice in ['A', 'B'])
              ChoiceChip(
                selected: room.snapshot['engagement']['myPollVote'] == choice,
                label: Text(
                  '${poll['option$choice']} · ${poll['count$choice']}',
                ),
                onSelected: canSendRoomActions && poll['status'] == 'OPEN'
                    ? (_) => voice.perform(
                        (id) =>
                            voice.api.vote(id, poll['id'] as String, choice),
                      )
                    : null,
              ),
          ],
        ),
      ],
    ),
  );

  Widget _buildTopic(
    BuildContext context,
    bool canSendRoomActions,
    bool isHost,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.push_pin_outlined),
    title: Text(
      room.chatTopic ?? context.l.setChatTopic,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
    subtitle: room.chatTopic == null ? null : Text(context.l.pinnedChatTopic),
    trailing: isHost
        ? IconButton(
            tooltip: room.chatTopic == null
                ? context.l.setChatTopic
                : context.l.editChatTopic,
            onPressed: canSendRoomActions
                ? () => editTopic(context, room.chatTopic)
                : null,
            icon: const Icon(Icons.edit_outlined),
          )
        : null,
  );

  List<Widget> _buildMutedCommenters(
    BuildContext context,
    Map<String, String?> participantNames,
    bool canSendRoomActions,
    bool isHost,
  ) {
    if (!isHost || room.mutedCommenters.isEmpty) return const [];

    return [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          context.l.mutedChatMembers,
          style: context.text.titleMedium,
        ),
      ),
      for (final memberId in room.mutedCommenters)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(participantNames[memberId] ?? context.l.participant),
          trailing: TextButton(
            onPressed: canSendRoomActions
                ? () => voice.perform(
                    (roomId) =>
                        voice.api.muteCommenter(roomId, memberId, false),
                  )
                : null,
            child: Text(context.l.unmuteInRoomChat),
          ),
        ),
    ];
  }

  Widget _buildEmptyState(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(context.l.noComments),
  );

  Widget _buildComment(
    BuildContext context,
    RoomMessage message,
    Map<String, String?> participantNames,
    Map<String, dynamic> reactionsByComment,
    bool canSendRoomActions,
    bool isHost,
  ) {
    final reaction = reactionsByComment[message.id];
    final hasReacted = reaction?['mine'] == 'HEART';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        message.author == widget.myId
            ? context.l.you
            : participantNames[message.author] ?? context.l.participant,
        style: context.text.labelLarge,
      ),
      subtitle: Text(message.type == 'GIF' ? 'GIF' : message.content),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: context.l.reaction,
            onPressed: canSendRoomActions && !room.chatMuted
                ? () => voice.perform(
                    (roomId) => voice.api.react(
                      roomId,
                      message.id,
                      hasReacted ? null : 'HEART',
                    ),
                  )
                : null,
            icon: Icon(hasReacted ? Icons.favorite : Icons.favorite_border),
          ),
          if (isHost) _buildCommentMenu(context, message, canSendRoomActions),
        ],
      ),
      leading: message.pinned
          ? const Icon(Icons.push_pin_outlined, size: 18)
          : null,
    );
  }

  Widget _buildCommentMenu(
    BuildContext context,
    RoomMessage message,
    bool canSendRoomActions,
  ) => PopupMenuButton<_CommentAction>(
    tooltip: context.l.commentActions,
    enabled: canSendRoomActions,
    onSelected: (action) => commentAction(context, message, action),
    itemBuilder: (_) => [
      PopupMenuItem(
        value: message.pinned ? _CommentAction.unpin : _CommentAction.pin,
        child: Text(
          message.pinned
              ? context.l.unpinChatComment
              : context.l.pinChatComment,
        ),
      ),
      if (message.author != room.hostId)
        PopupMenuItem(
          value: room.mutedCommenters.contains(message.author)
              ? _CommentAction.unmute
              : _CommentAction.mute,
          child: Text(
            room.mutedCommenters.contains(message.author)
                ? context.l.unmuteInRoomChat
                : context.l.muteInRoomChat,
          ),
        ),
      PopupMenuItem(
        value: _CommentAction.delete,
        child: Text(context.l.deleteChatComment),
      ),
    ],
  );
}

class RoomCommentComposer extends StatefulWidget {
  const RoomCommentComposer({
    required this.voice,
    required this.room,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;

  @override
  State<RoomCommentComposer> createState() => _RoomCommentComposerState();
}

class _RoomCommentComposerState extends State<RoomCommentComposer> {
  late final _controller = TextEditingController(text: widget.voice.draft);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final draft = _controller.text;
    if (draft.trim().isEmpty || draft.trim().length > 500) return;
    final sent = await widget.voice.perform(
      (id) => widget.voice.api.comment(id, draft.trim()),
    );
    if (!sent || widget.voice.draft != draft) return;
    widget.voice.draft = '';
    if (mounted) setState(_controller.clear);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.room.chatMuted) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xs),
        child: Semantics(
          liveRegion: true,
          child: Text(context.l.chatPostingMuted),
        ),
      );
    }
    final canSend =
        widget.voice.connected && widget.voice.fresh && !widget.voice.busy;
    return TextField(
      controller: _controller,
      maxLength: 500,
      minLines: 1,
      maxLines: 3,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (draft) {
        widget.voice.draft = draft;
        setState(() {});
      },
      decoration: InputDecoration(
        labelText: context.l.write,
        counterText: '',
        suffixIcon: IconButton(
          tooltip: context.l.send,
          onPressed: canSend && _controller.text.trim().isNotEmpty
              ? _send
              : null,
          icon: const Icon(Icons.send),
        ),
      ),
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
