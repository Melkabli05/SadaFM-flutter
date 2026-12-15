import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/room_gif_search.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comments.dart';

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
    this.onViewAllComments,
    this.onReplySelected,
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
  final VoidCallback? onViewAllComments;
  final ValueChanged<RoomMessage>? onReplySelected;

  Future<void> _editTopic(BuildContext context, String? current) async {
    final topic = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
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
      if (showContext && (room.chatTopic != null || isHost))
        _buildTopic(context, canSendRoomActions, isHost),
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
    );
    if (expandedComments) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final commentsFloor =
              MediaQuery.textScalerOf(context).scale(16) * 2 + Space.md;
          final contextLimit = (constraints.maxHeight - commentsFloor)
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
        Row(
          children: [
            Expanded(
              child: Text(
                context.l.roomComments,
                style: context.text.titleMedium,
              ),
            ),
            if (maxVisibleComments != null &&
                room.messages.length > maxVisibleComments! &&
                onViewAllComments != null)
              IconButton(
                key: const ValueKey('room-view-all-comments'),
                tooltip: context.l.roomViewAllComments,
                constraints: const BoxConstraints.tightFor(
                  width: Space.xxxxl,
                  height: Space.xxxxl,
                ),
                onPressed: onViewAllComments,
                icon: const Icon(Icons.open_in_full),
              ),
          ],
        ),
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

  Widget _buildTopic(BuildContext context, bool canAct, bool isHost) => Padding(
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
            room.chatTopic ?? context.l.setChatTopic,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium,
          ),
        ),
        if (isHost)
          IconButton(
            tooltip: room.chatTopic == null
                ? context.l.setChatTopic
                : context.l.editChatTopic,
            onPressed: canAct
                ? () => _editTopic(context, room.chatTopic)
                : null,
            icon: const Icon(Icons.edit_outlined),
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

  @override
  State<RoomCommentComposer> createState() => _RoomCommentComposerState();
}

class _RoomCommentComposerState extends State<RoomCommentComposer> {
  late final _controller = TextEditingController(text: widget.voice.draft);
  late String _lastDraft = widget.voice.draft;
  late List<RoomCommentMention> _mentions = [...widget.voice.draftMentions];

  ({int start, int end, String query})? get _activeMention {
    final value = _controller.value;
    if (!value.selection.isValid || !value.selection.isCollapsed) return null;
    final cursor = value.selection.extentOffset;
    if (cursor < 0 || cursor > value.text.length) return null;
    final beforeCursor = value.text.substring(0, cursor);
    final match = RegExp(r'(^|\s)@([^\s@]*)$').firstMatch(beforeCursor);
    if (match == null) return null;
    return (
      start: match.start + match.group(1)!.length,
      end: cursor,
      query: match.group(2) ?? '',
    );
  }

  List<RoomSpeaker> get _mentionSuggestions {
    final active = _activeMention;
    if (active == null) return const [];
    final query = active.query.toLowerCase();
    return widget.participants
        .where(
          (participant) =>
              participant.id != widget.myId &&
              (query.isEmpty ||
                  (participant.username?.toLowerCase().contains(query) ??
                      false) ||
                  (participant.name?.toLowerCase().contains(query) ?? false)),
        )
        .take(4)
        .toList();
  }

  void _onDraftChanged(String draft) {
    final old = _lastDraft;
    var prefix = 0;
    while (prefix < old.length &&
        prefix < draft.length &&
        old.codeUnitAt(prefix) == draft.codeUnitAt(prefix)) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < old.length - prefix &&
        suffix < draft.length - prefix &&
        old.codeUnitAt(old.length - suffix - 1) ==
            draft.codeUnitAt(draft.length - suffix - 1)) {
      suffix++;
    }
    final oldChangeEnd = old.length - suffix;
    final delta = draft.length - old.length;
    _mentions = [
      for (final mention in _mentions)
        if (mention.offset + mention.length <= prefix)
          mention
        else if (mention.offset >= oldChangeEnd)
          RoomCommentMention(
            userId: mention.userId,
            offset: mention.offset + delta,
            length: mention.length,
            username: mention.username,
            displayName: mention.displayName,
          ),
    ];
    _lastDraft = draft;
    widget.voice.draft = draft;
    widget.voice.draftMentions = _mentions;
    setState(() {});
  }

  void _selectMention(RoomSpeaker participant) {
    final active = _activeMention;
    if (active == null) return;
    final display = participant.username ?? participant.name ?? '';
    if (display.isEmpty) return;
    final token = '@$display ';
    final old = _controller.text;
    final next = old.replaceRange(active.start, active.end, token);
    final delta = token.length - (active.end - active.start);
    _mentions = [
      for (final mention in _mentions)
        if (mention.offset + mention.length <= active.start)
          mention
        else if (mention.offset >= active.end)
          RoomCommentMention(
            userId: mention.userId,
            offset: mention.offset + delta,
            length: mention.length,
            username: mention.username,
            displayName: mention.displayName,
          ),
      RoomCommentMention(
        userId: participant.id,
        offset: active.start,
        length: token.trimRight().length,
        username: participant.username,
        displayName: participant.name,
      ),
    ];
    _lastDraft = next;
    widget.voice.draft = next;
    widget.voice.draftMentions = _mentions;
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: active.start + token.length),
    );
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final draft = _controller.text;
    if (draft.trim().isEmpty || draft.trim().length > 500) return;
    final beforeIds =
        widget.voice.joined?.messages.map((message) => message.id).toSet() ??
        const <String>{};
    final sentAt = DateTime.now();
    final sent = await widget.voice.perform(
      (id) => widget.voice.api.comment(
        id,
        type: 'TEXT',
        content: draft.trim(),
        replyTo: widget.replyTo?.id,
        mentions: _mentions,
      ),
    );
    if (widget.voice.draft != draft) return;
    final reconciled =
        !sent &&
        (widget.voice.joined?.messages.any(
              (message) =>
                  !beforeIds.contains(message.id) &&
                  message.author == widget.myId &&
                  message.type == 'TEXT' &&
                  message.content == draft.trim() &&
                  message.replyTo == widget.replyTo?.id &&
                  message.createdAt != null &&
                  !message.createdAt!.isBefore(
                    sentAt.subtract(const Duration(seconds: 3)),
                  ),
            ) ??
            false);
    if (!sent && !reconciled) return;
    widget.voice.draft = '';
    widget.voice.draftMentions = [];
    _mentions = [];
    _lastDraft = '';
    widget.onClearReply?.call();
    if (mounted) setState(_controller.clear);
  }

  Future<void> _openGifPicker() async {
    if (widget.gifApiKey.trim().isEmpty) return;
    final gif = await showModalBottomSheet<RoomGif>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => RoomGifPicker(
        apiKey: widget.gifApiKey,
        customerId: widget.myId,
        language: widget.room.room.language,
      ),
    );
    if (gif == null || !mounted) return;
    await widget.voice.perform(
      (id) => widget.voice.api.comment(
        id,
        type: 'GIF',
        content: gif.url,
        width: gif.width,
        height: gif.height,
      ),
    );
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
    final mentionSuggestions = _mentionSuggestions;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mentionSuggestions.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: Space.xs),
            padding: const EdgeInsets.all(Space.xs),
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final participant in mentionSuggestions)
                  ActionChip(
                    avatar: PersonAvatar(
                      participant.name ?? context.l.participant,
                      radius: 12,
                      imageUrl: participant.avatarUrl,
                      imageOrigin: widget.imageOrigin,
                    ),
                    label: Text(
                      participant.name ?? context.l.participant,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () => _selectMention(participant),
                  ),
              ],
            ),
          ),
        if (widget.replyTo != null)
          Container(
            margin: const EdgeInsets.only(bottom: Space.xs),
            padding: const EdgeInsetsDirectional.fromSTEB(
              Space.sm,
              Space.xs,
              Space.xs,
              Space.xs,
            ),
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: BorderDirectional(
                start: BorderSide(color: context.colors.primary, width: 3),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.l.replyingTo(widget.replyTo!.content),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: context.l.clearReply,
                  onPressed: widget.onClearReply,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (gifEnabled)
              IconButton(
                tooltip: context.l.openGifs,
                onPressed: canSend ? _openGifPicker : null,
                icon: const Icon(Icons.gif_box_outlined),
              ),
            Expanded(
              child: TextField(
                key: ValueKey('room-comment-composer-${widget.room.room.id}'),
                controller: _controller,
                focusNode: widget.focusNode,
                maxLength: 500,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                onChanged: _onDraftChanged,
                decoration: InputDecoration(
                  labelText: context.l.write,
                  counterText: '',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: Space.xs),
            IconButton.filled(
              key: const ValueKey('room-send-comment'),
              tooltip: context.l.send,
              onPressed: canSend && _controller.text.trim().isNotEmpty
                  ? _sendText
                  : null,
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ],
    );
  }
}

class RoomGifPicker extends StatefulWidget {
  const RoomGifPicker({
    required this.apiKey,
    required this.customerId,
    required this.language,
    super.key,
  });

  final String apiKey;
  final String customerId;
  final String language;

  @override
  State<RoomGifPicker> createState() => _RoomGifPickerState();
}

class _RoomGifPickerState extends State<RoomGifPicker> {
  late final http.Client _client = http.Client();
  late final RoomGifSearch _search = RoomGifSearch(
    client: _client,
    apiKey: widget.apiKey,
  );
  final _query = TextEditingController();
  Timer? _debounce;
  List<RoomGif> _gifs = const [];
  Object? _error;
  bool _loading = true;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.cancel();
    _client.close();
    _query.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    _search.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final gifs = await _search.search(
        _query.text,
        customerId: widget.customerId,
        locale: RoomGifSearch.localeForLanguage(widget.language),
      );
      if (!mounted || request != _request) return;
      setState(() {
        _gifs = gifs;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      Space.lg,
      Space.lg,
      Space.lg,
      MediaQuery.viewInsetsOf(context).bottom + Space.lg,
    ),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l.gifs, style: context.text.titleLarge),
          const SizedBox(height: Space.sm),
          TextField(
            key: const ValueKey('room-gif-search'),
            controller: _query,
            onChanged: _changed,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              labelText: context.l.searchGifs,
            ),
          ),
          const SizedBox(height: Space.sm),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.l.gifSearchFailed),
                        TextButton(
                          onPressed: _load,
                          child: Text(context.l.retryBluetoothPermission),
                        ),
                      ],
                    ),
                  )
                : _gifs.isEmpty
                ? Center(child: Text(context.l.noGifs))
                : GridView.builder(
                    key: const ValueKey('room-gif-results'),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: Space.sm,
                          crossAxisSpacing: Space.sm,
                        ),
                    itemCount: _gifs.length,
                    itemBuilder: (context, index) {
                      final gif = _gifs[index];
                      return Semantics(
                        button: true,
                        label: gif.title.isEmpty ? context.l.gif : gif.title,
                        child: InkWell(
                          onTap: () => Navigator.pop(context, gif),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              gif.previewUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}
