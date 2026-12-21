import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_bar.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comments.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_gif_picker.dart';

class LiveConversation extends StatelessWidget {
  const LiveConversation({
    required this.voice,
    required this.room,
    required this.myId,
    this.nativeLanguage = '',
    this.imageOrigin,
    this.maxVisibleComments,
    this.expandedComments = false,
    this.showPoll = true,
    this.showContext = true,
    this.commentsKey,
    this.commentsFocused = false,
    this.onToggleCommentsFocus,
    this.onReplySelected,
    this.onOpenFullFeed,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String myId;
  final String nativeLanguage;
  final Uri? imageOrigin;
  final int? maxVisibleComments;
  final bool expandedComments;
  final bool showPoll;
  final bool showContext;
  final Key? commentsKey;
  final bool commentsFocused;
  final VoidCallback? onToggleCommentsFocus;
  final ValueChanged<RoomMessage>? onReplySelected;
  final VoidCallback? onOpenFullFeed;

  Future<void> _editTopic(BuildContext context, String? current) async {
    final topic = await showRoomSessionSheet<String>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      builder: (_) => _ChatTopicSheet(current: current),
    );
    if (topic == null || !context.mounted) return;
    await voice.perform(
      (id) => topic.isEmpty
          ? voice.api.clearChatTopic(id)
          : voice.api.pinChatTopic(id, topic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canSendRoomActions = voice.fresh && !voice.busy;
    final isHost = room.role == 'HOST';
    final participants = {
      for (final participant in [...room.speakers, ...room.audience])
        participant.id: participant,
    };
    final poll = room.poll;
    final contextControls = [
      if (showPoll && poll != null)
        _buildPoll(context, poll, canSendRoomActions),
      if (showContext && room.chatTopic != null) _buildTopic(context),
      if (showContext && isHost && room.mutedCommenters.isNotEmpty)
        _buildMutedCommenters(context, {
          for (final entry in participants.entries) entry.key: entry.value.name,
        }, canSendRoomActions),
    ];
    final comments = RoomComments(
      key: commentsKey ?? ValueKey('room-comments-${room.room.id}'),
      voice: voice,
      room: room,
      myId: myId,
      nativeLanguage: nativeLanguage,
      imageOrigin: imageOrigin,
      maxVisibleComments: maxVisibleComments,
      expanded: expandedComments,
      onReplySelected: onReplySelected,
      onOpenFullFeed: onOpenFullFeed,
    );
    final focusLabel = commentsFocused
        ? context.l.roomBackToConversation
        : context.l.roomViewAllComments;
    final focusIcon = Icon(
      commentsFocused ? Icons.expand_less : Icons.expand_more,
    );
    const focusKey = ValueKey('room-toggle-comments-focus');
    final header = Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              context.l.roomComments,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall,
            ),
          ),
        ),
        if (onToggleCommentsFocus != null)
          IconButton(
            key: focusKey,
            tooltip: focusLabel,
            constraints: const BoxConstraints.tightFor(
              width: Space.xxxxl,
              height: Space.xxxxl,
            ),
            onPressed: onToggleCommentsFocus,
            icon: focusIcon,
          ),
        if (showContext && isHost)
          IconButton(
            tooltip: room.chatTopic == null
                ? context.l.setChatTopic
                : context.l.editChatTopic,
            onPressed: canSendRoomActions
                ? () => _editTopic(context, room.chatTopic)
                : null,
            icon: const Icon(Icons.edit_note),
          ),
      ],
    );
    if (expandedComments) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final commentsFloor =
              MediaQuery.textScalerOf(context).scale(16) * 2 + Space.md;
          final showHeader =
              (onToggleCommentsFocus != null || (showContext && isHost)) &&
              constraints.maxHeight >= commentsFloor + Space.xxxxl;
          final contextLimit =
              (constraints.maxHeight -
                      commentsFloor -
                      (showHeader ? Space.xxxxl : 0))
                  .clamp(0.0, constraints.maxHeight)
                  .toDouble();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (contextControls.isNotEmpty && contextLimit > 0)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: contextLimit),
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.manual,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: contextControls,
                    ),
                  ),
                ),
              if (showHeader) header,
              Expanded(child: comments),
            ],
          );
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...contextControls,
        const SizedBox(height: Space.md),
        header,
        comments,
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
        Row(
          children: [
            Expanded(
              child: Text(
                poll['question'] as String,
                style: context.text.titleMedium,
              ),
            ),
            if (room.canManage && poll['status'] == 'OPEN')
              Consumer(
                builder: (context, ref, _) => IconButton(
                  tooltip: context.l.closePoll,
                  onPressed: canSendRoomActions
                      ? () => ref
                            .read(liveActivityActionsProvider(voice))
                            .closePoll(poll['id'] as String)
                      : null,
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
              ),
          ],
        ),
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

  Widget _buildTopic(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: Row(
      children: [
        Icon(
          Icons.push_pin_outlined,
          size: 18,
          color: context.colors.onSurfaceVariant,
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(
            room.chatTopic!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium,
          ),
        ),
      ],
    ),
  );

  Widget _buildMutedCommenters(
    BuildContext context,
    Map<String, String?> names,
    bool canAct,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(context.l.mutedChatMembers, style: context.text.titleSmall),
      children: [
        for (final id in room.mutedCommenters)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(names[id] ?? context.l.participant),
            trailing: TextButton(
              onPressed: canAct
                  ? () => voice.perform(
                      (roomId) => voice.api.muteCommenter(roomId, id, false),
                    )
                  : null,
              child: Text(context.l.unmuteInRoomChat),
            ),
          ),
      ],
    ),
  );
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
      Space.lg,
      Space.md,
      Space.lg,
      MediaQuery.viewInsetsOf(context).bottom + Space.md,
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
        const SizedBox(height: Space.md),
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
        const SizedBox(height: Space.sm),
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

class RoomCommentComposer extends StatefulWidget {
  const RoomCommentComposer({
    required this.voice,
    required this.room,
    required this.myId,
    required this.nativeLanguage,
    required this.participants,
    this.imageOrigin,
    required this.gifApiKey,
    this.replyTo,
    this.onClearReply,
    this.focusNode,
    this.keyboardOpen = false,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String myId;
  final String nativeLanguage;
  final List<RoomSpeaker> participants;
  final Uri? imageOrigin;
  final String gifApiKey;
  final RoomMessage? replyTo;
  final VoidCallback? onClearReply;
  final FocusNode? focusNode;
  final bool keyboardOpen;

  @override
  State<RoomCommentComposer> createState() => _RoomCommentComposerState();
}

class _RoomCommentComposerState extends State<RoomCommentComposer> {
  final _localFocus = FocusNode(debugLabel: 'Room comment');
  FocusNode get _focus => widget.focusNode ?? _localFocus;
  late final _controller = RoomMentionController(
    text: widget.voice.draft,
    mentions: widget.voice.draftMentions,
  )..addListener(_saveDraft);

  void _saveDraft() {
    widget.voice.draft = _controller.text;
    widget.voice.draftMentions = _controller.mentions;
  }

  Future<RoomAudiencePage> _searchParticipants(
    String query,
    String? cursor,
  ) async {
    final response = await widget.voice.api.audience(
      widget.room.room.id,
      cursor: cursor,
      query: query,
    );
    return RoomAudiencePage.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> _browseListeners() async {
    final query = _controller.activeMention;
    final roomId = widget.room.room.id;
    if (query == null) return;
    final person = await showRoomSessionSheet<RoomSpeaker>(
      context: context,
      voice: widget.voice,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => RoomAudienceSheet(
        voice: widget.voice,
        room: widget.voice.joined ?? widget.room,
        currentUserId: widget.myId,
        imageOrigin: widget.imageOrigin,
        pickingMention: true,
        initialQuery: query.query,
      ),
    );
    if (!mounted ||
        person == null ||
        widget.voice.roomId != roomId ||
        _controller.activeMention != query) {
      return;
    }
    if (_controller.selectMention(person)) _focus.requestFocus();
  }

  @override
  void dispose() {
    _controller.dispose();
    _localFocus.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final draft = _controller.text;
    final value = draft.trim();
    if (value.isEmpty || value.characters.length > roomCommentLimit) return;
    final roomId = widget.room.room.id;
    final voice = widget.voice;
    final myId = widget.myId;
    final replyId = widget.replyTo?.id;
    final mentions = _controller.mentionsForTrimmedText;
    final beforeIds =
        voice.joined?.messages.map((message) => message.id).toSet() ??
        const <String>{};
    final sentAt = DateTime.now();
    final sent = await voice.perform(
      (id) => voice.api.comment(
        id,
        type: 'TEXT',
        content: value,
        replyTo: replyId,
        mentions: mentions,
      ),
    );
    if (voice.joined?.room.id != roomId ||
        voice.draft != draft ||
        (mounted ? widget.replyTo?.id : voice.draftReplyTo?.id) != replyId) {
      return;
    }
    final reconciled =
        !sent &&
        (voice.joined?.messages.any(
              (message) =>
                  !beforeIds.contains(message.id) &&
                  message.author == myId &&
                  message.type == 'TEXT' &&
                  message.content == value &&
                  message.replyTo == replyId &&
                  message.createdAt != null &&
                  !message.createdAt!.isBefore(
                    sentAt.subtract(const Duration(seconds: 3)),
                  ),
            ) ??
            false);
    if (!sent && !reconciled) return;
    voice.draft = '';
    voice.draftMentions = [];
    voice.draftReplyTo = null;
    if (!mounted) return;
    widget.onClearReply?.call();
    setState(_controller.clear);
  }

  Future<void> _openGifPicker() async {
    if (widget.gifApiKey.trim().isEmpty) return;
    final voice = widget.voice;
    final roomId = voice.roomId;
    final replyId = widget.replyTo?.id;
    final gif = await showRoomSessionSheet<RoomGif>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => RoomGifPicker(
        apiKey: widget.gifApiKey,
        customerId: widget.myId,
        language: widget.room.room.language,
      ),
    );
    if (gif == null || !mounted || voice.roomId != roomId) return;
    final sent = await voice.perform(
      (id) => voice.api.comment(
        id,
        type: 'GIF',
        content: gif.url,
        replyTo: replyId,
        width: gif.width,
        height: gif.height,
      ),
    );
    if (!sent ||
        voice.roomId != roomId ||
        (mounted ? widget.replyTo?.id : voice.draftReplyTo?.id) != replyId ||
        replyId == null) {
      return;
    }
    voice.draftReplyTo = null;
    if (mounted) widget.onClearReply?.call();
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
    final gifEnabled = widget.gifApiKey.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.replyTo case final reply?)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: RoomCommentReplyBanner(
              preview: roomCommentPreview(context, reply),
              compact: widget.keyboardOpen,
              onClear: widget.onClearReply,
            ),
          ),
        RoomMentionBar(
          key: ValueKey((widget.room.room.id, widget.myId)),
          controller: _controller,
          focusNode: _focus,
          participants: widget.participants,
          myId: widget.myId,
          replyAuthorId: widget.replyTo?.author,
          recentAuthors: widget.room.messages.reversed.map(
            (message) => message.author,
          ),
          imageOrigin: widget.imageOrigin,
          onSearch: widget.room.hasMoreAudience && canSend
              ? _searchParticipants
              : null,
          onBrowseListeners: widget.room.hasMoreAudience && canSend
              ? _browseListeners
              : null,
        ),
        RoomCommentInput(
          fieldKey: ValueKey('room-comment-composer-${widget.room.room.id}'),
          inDock: true,
          compact: widget.keyboardOpen,
          controller: _controller,
          focusNode: _focus,
          onSend: canSend ? _sendText : null,
          attachmentAction: ListenableBuilder(
            listenable: Listenable.merge([_controller, _focus]),
            builder: (context, _) {
              final mention = RoomMentionButton(
                controller: _controller,
                focusNode: _focus,
              );
              if (!gifEnabled ||
                  (_focus.hasFocus && _controller.activeMention != null)) {
                return mention;
              }
              return SizedBox(
                width: Space.xxxxl * 2,
                child: Row(
                  children: [
                    mention,
                    Tooltip(
                      message: context.l.openGifs,
                      child: TextButton(
                        onPressed: canSend ? _openGifPicker : null,
                        style: TextButton.styleFrom(
                          minimumSize: const Size.square(Space.xxxxl),
                          maximumSize: const Size.square(Space.xxxxl),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(context.l.gif),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
