import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

const _commentReactions = <String, (String, String)>{
  'HEART': ('❤️', 'reactionHeart'),
  'THUMBS_UP': ('👍', 'reactionThumbsUp'),
  'LAUGH': ('😂', 'reactionLaugh'),
  'CLAP': ('👏', 'reactionClap'),
  'FIRE': ('🔥', 'reactionFire'),
  'SMILE': ('😊', 'reactionSmile'),
  'SPARKLES': ('✨', 'reactionSparkles'),
  'WOW': ('😮', 'reactionWow'),
  'THANKS': ('🙏', 'reactionThanks'),
  'PARTY': ('🎉', 'reactionParty'),
};

String roomCommentPreview(BuildContext context, RoomMessage message) =>
    message.type == 'GIF' ? context.l.gif : message.content;

class RoomComments extends StatefulWidget {
  const RoomComments({
    required this.voice,
    required this.room,
    required this.myId,
    required this.nativeLanguage,
    this.maxVisibleComments,
    this.imageOrigin,
    this.expanded = false,
    this.onReplySelected,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String myId;
  final String nativeLanguage;
  final int? maxVisibleComments;
  final Uri? imageOrigin;
  final bool expanded;
  final ValueChanged<RoomMessage>? onReplySelected;

  @override
  State<RoomComments> createState() => _RoomCommentsState();
}

class _RoomCommentsState extends State<RoomComments> {
  final ScrollController _scrollController = ScrollController();
  bool _nearLatest = true;
  final Set<String> _deferredLatest = {};
  String? _selectedMessageId;
  final Map<String, String> _translations = {};

  JoinedRoom get room => widget.room;
  LiveVoice get voice => widget.voice;

  @override
  void didUpdateWidget(covariant RoomComments oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room.room.id != room.room.id) {
      _deferredLatest.clear();
      _nearLatest = true;
      return;
    }
    final previous = oldWidget.room.messages;
    final current = room.messages;
    // Keep new live-edge rows out of the reversed list while reading history.
    // Older history, edits and deletes still reconcile from the snapshot.
    final newAtLiveEdge = appendedRoomCommentIds(previous, current);
    if (_deferredLatest.isNotEmpty) {
      final currentIds = current.map((message) => message.id).toSet();
      _deferredLatest.removeWhere((id) => !currentIds.contains(id));
    }
    if (!_nearLatest) {
      _deferredLatest.addAll(newAtLiveEdge);
    } else if (newAtLiveEdge.isNotEmpty &&
        oldWidget.expanded &&
        widget.expanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _nearLatest) _jumpToLatest();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final nearLatest = _scrollController.position.extentBefore < 96;
    if (nearLatest == _nearLatest) return;
    setState(() {
      _nearLatest = nearLatest;
      if (nearLatest) _deferredLatest.clear();
    });
  }

  void _jumpToLatest() {
    if (!_scrollController.hasClients) return;
    final duration = SadaMotion.duration(context, SadaMotion.standard);
    final latest = _scrollController.position.minScrollExtent;
    if (duration == Duration.zero) {
      _scrollController.jumpTo(latest);
    } else {
      _scrollController.animateTo(
        latest,
        duration: duration,
        curve: SadaMotion.spatialCurve,
      );
    }
    setState(() {
      _nearLatest = true;
      _deferredLatest.clear();
    });
  }

  Future<void> _openActions(RoomMessage message) async {
    final participant = _participants[message.author];
    setState(() => _selectedMessageId = message.id);
    unawaited(HapticFeedback.lightImpact());
    final result = await showRoomSessionSheet<_CommentActionResult>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      showDragHandle: true,
      barrierColor: context.colors.scrim.withValues(alpha: 0.3),
      builder: (context) => _CommentActionsSheet(
        author: message.author == widget.myId
            ? context.l.you
            : participant?.name ?? context.l.participant,
        content: message.content,
        actions: _availableActions(message),
        canReact: voice.fresh && !voice.busy && !room.chatMuted,
        selectedReaction: _reactionFor(message.id)?['mine'] as String?,
      ),
    );
    if (!mounted) return;
    setState(() => _selectedMessageId = null);
    if (result == null) return;
    if (result.reaction != null) {
      await HapticFeedback.selectionClick();
      await _react(message, result.reaction!);
      return;
    }
    switch (result.action) {
      case _CommentAction.copy:
        await Clipboard.setData(ClipboardData(text: message.content));
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(context.l.copyMessage)));
        }
      case _CommentAction.reply:
        widget.onReplySelected?.call(message);
      case _CommentAction.correct:
        await _suggestCorrection(message);
      case _CommentAction.translate:
        await _translate(message);
      case _CommentAction.pin:
        await voice.perform((id) => voice.api.pinComment(id, message.id, true));
      case _CommentAction.unpin:
        await voice.perform(
          (id) => voice.api.pinComment(id, message.id, false),
        );
      case _CommentAction.mute:
        final confirmed = await confirmAction(
          context,
          context.l.muteInRoomChat,
          description: context.l.muteChatMemberPrompt,
          action: context.l.mute,
        );
        if (confirmed && mounted) {
          await voice.perform(
            (id) => voice.api.muteCommenter(id, message.author, true),
          );
        }
      case _CommentAction.unmute:
        await voice.perform(
          (id) => voice.api.muteCommenter(id, message.author, false),
        );
      case _CommentAction.delete:
        final confirmed = await confirmAction(
          context,
          context.l.deleteChatComment,
          description: context.l.deleteChatCommentPrompt,
          action: context.l.remove,
          isDestructive: true,
        );
        if (confirmed && mounted) {
          await voice.perform((id) => voice.api.deleteComment(id, message.id));
        }
      case null:
        break;
    }
  }

  List<_CommentAction> _availableActions(RoomMessage message) => [
    if (widget.onReplySelected != null) _CommentAction.reply,
    if (voice.fresh && !voice.busy && message.type == 'TEXT' && !room.chatMuted)
      _CommentAction.correct,
    if (voice.fresh && !voice.busy && message.type != 'GIF')
      _CommentAction.translate,
    _CommentAction.copy,
    if (voice.fresh && !voice.busy && room.canManage) ...[
      message.pinned ? _CommentAction.unpin : _CommentAction.pin,
      if (message.author != room.hostId)
        room.mutedCommenters.contains(message.author)
            ? _CommentAction.unmute
            : _CommentAction.mute,
      _CommentAction.delete,
    ],
  ];

  Future<void> _react(RoomMessage message, String reaction) async {
    if (!voice.fresh || voice.busy || room.chatMuted) return;
    final current = _reactionFor(message.id);
    await voice.perform(
      (id) => voice.api.react(
        id,
        message.id,
        current?['mine'] == reaction ? null : reaction,
      ),
    );
  }

  Future<void> _suggestCorrection(RoomMessage original) async {
    await showRoomSessionSheet<void>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      builder: (context) => _CorrectionComposer(
        original: original.content,
        canSubmit: voice.fresh && !voice.busy && !room.chatMuted,
        onSubmit: (draft) => voice.perform(
          (id) => voice.api.comment(
            id,
            type: 'CORRECTION',
            content: original.content,
            correctedContent: draft.corrected,
            tip: draft.explanation,
            replyTo: original.id,
          ),
        ),
      ),
    );
  }

  Future<void> _translate(RoomMessage message) async {
    if (widget.nativeLanguage.isEmpty || !voice.fresh || voice.busy) return;
    try {
      final response = await voice.api.translateComment(
        room.room.id,
        message.id,
        widget.nativeLanguage,
      );
      final payload = response.data as Map<String, dynamic>;
      final text = payload['translatedText'] as String?;
      if (!mounted) return;
      setState(() {
        _translations[message.id] = text ?? context.l.translationUnavailable;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
    }
  }

  Future<void> _resolveCorrection(RoomMessage message, String status) async {
    if (!voice.fresh || voice.busy) return;
    final confirmed = await confirmAction(
      context,
      status == 'ACCEPTED'
          ? context.l.acceptCorrection
          : context.l.dismissCorrection,
      description: context.l.resolveCorrectionPrompt,
      action: status == 'ACCEPTED' ? context.l.accept : context.l.dismiss,
    );
    if (confirmed && mounted) {
      await voice.perform(
        (id) => voice.api.resolveCorrection(id, message.id, status),
      );
    }
  }

  Map<String, RoomSpeaker> get _participants => {
    for (final participant in [...room.speakers, ...room.audience])
      participant.id: participant,
  };

  Map<String, dynamic>? _reactionFor(String commentId) {
    final reactions = room.snapshot['chat']['reactions'] as List? ?? const [];
    for (final raw in reactions) {
      if (raw is Map<String, dynamic> && raw['commentId'] == commentId) {
        return raw;
      }
    }
    return null;
  }

  Future<void> _openOriginal(String commentId) async {
    final roomId = room.room.id;
    await showRoomSessionSheet<void>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _OriginalCommentSheet(
        voice: voice,
        roomId: roomId,
        commentId: commentId,
        myId: widget.myId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = room.messages;
    final byId = {for (final message in snapshot) message.id: message};
    final messages = snapshot
        .where((message) => !_deferredLatest.contains(message.id))
        .toList();
    if (!widget.expanded) {
      final visibleCount = (widget.maxVisibleComments ?? 3).clamp(
        0,
        messages.length,
      );
      final start = messages.length - visibleCount;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = start; index < messages.length; index++)
            _buildItem(context, messages, byId, index),
        ],
      );
    }
    if (messages.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          child: Text(context.l.noComments),
        ),
      );
    }
    return Stack(
      alignment: AlignmentDirectional.topCenter,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification is ScrollUpdateNotification ||
                notification is ScrollEndNotification) {
              _onScroll();
            }
            return false;
          },
          child: ListView.builder(
            reverse: true,
            key: PageStorageKey('room-comments-${room.room.id}'),
            controller: _scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            padding: const EdgeInsetsDirectional.fromSTEB(
              Space.xs,
              Space.sm,
              Space.xs,
              Space.lg,
            ),
            itemCount: messages.length,
            findChildIndexCallback: (key) {
              if (key is! ValueKey<String>) return null;
              final index = messages.indexWhere(
                (message) => message.id == key.value,
              );
              return index < 0 ? null : messages.length - 1 - index;
            },
            itemBuilder: (context, index) => _buildItem(
              context,
              messages,
              byId,
              messages.length - 1 - index,
            ),
          ),
        ),
        if (_deferredLatest.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: FilledButton.tonalIcon(
              style: context.tonalActionStyle,
              key: const ValueKey('room-new-comments'),
              onPressed: _jumpToLatest,
              icon: const Icon(Icons.arrow_downward),
              label: Text(context.l.newComments(_deferredLatest.length)),
            ),
          ),
      ],
    );
  }

  Widget _buildItem(
    BuildContext context,
    List<RoomMessage> messages,
    Map<String, RoomMessage> byId,
    int index,
  ) {
    final message = messages[index];
    final participant = _participants[message.author];
    final original = byId[message.replyTo];
    return _CommentItem(
      key: ValueKey(message.id),
      message: message,
      participant: participant,
      imageOrigin: widget.imageOrigin,
      author: message.author == widget.myId
          ? context.l.you
          : _participants[message.author]?.name ?? context.l.participant,
      authorRole: _authorRole(message),
      showAuthor: _showAuthor(messages, index),
      replyPreview: original == null
          ? null
          : roomCommentPreview(context, original),
      onOpenOriginal: original == null
          ? null
          : () => _openOriginal(original.id),
      correctionForMe: _correctionForMe(message),
      reaction: _reactionFor(message.id),
      translatedText: _translations[message.id],
      onOpenActions: () => _openActions(message),
      onResolve: (status) => _resolveCorrection(message, status),
      canResolve: voice.fresh && !voice.busy,
      onReaction: (reaction) => _react(message, reaction),
      canReact: voice.fresh && !voice.busy && !room.chatMuted,
      selected: _selectedMessageId == message.id,
      onAuthorTap: participant == null
          ? null
          : () => showRoomParticipantQuickSheet(
              context,
              voice: voice,
              room: room,
              participant: participant,
              currentUserId: widget.myId,
              imageOrigin: widget.imageOrigin,
              onStage: room.speakers.any(
                (speaker) => speaker.id == participant.id,
              ),
            ),
      onReplySelected: widget.onReplySelected == null
          ? null
          : () => widget.onReplySelected!(message),
    );
  }

  String? _authorRole(RoomMessage message) => message.author == room.hostId
      ? context.l.host
      : room.moderators.contains(message.author)
      ? context.l.moderatorRole
      : null;

  bool _showAuthor(List<RoomMessage> messages, int index) {
    if (index == 0) return true;
    final previous = messages[index - 1];
    final current = messages[index];
    if (previous.author != current.author) return true;
    if (previous.createdAt == null || current.createdAt == null) return false;
    return current.createdAt!.difference(previous.createdAt!).inMinutes > 5;
  }

  bool _correctionForMe(RoomMessage message) {
    if (message.correctionForAuthorId == widget.myId) return true;
    if (message.correctionForAuthorId != null || message.replyTo == null) {
      return false;
    }
    return room.messages.any(
      (candidate) =>
          candidate.id == message.replyTo && candidate.author == widget.myId,
    );
  }
}

class _CommentItem extends StatefulWidget {
  const _CommentItem({
    required this.message,
    required this.participant,
    required this.imageOrigin,
    required this.author,
    required this.authorRole,
    required this.showAuthor,
    required this.replyPreview,
    required this.onOpenOriginal,
    required this.correctionForMe,
    required this.reaction,
    required this.translatedText,
    required this.onOpenActions,
    required this.onResolve,
    required this.canResolve,
    required this.onReaction,
    required this.canReact,
    required this.selected,
    required this.onAuthorTap,
    required this.onReplySelected,
    super.key,
  });

  final RoomMessage message;
  final RoomSpeaker? participant;
  final Uri? imageOrigin;
  final String author;
  final String? authorRole;
  final bool showAuthor;
  final String? replyPreview;
  final VoidCallback? onOpenOriginal;
  final bool correctionForMe;
  final Map<String, dynamic>? reaction;
  final String? translatedText;
  final VoidCallback onOpenActions;
  final ValueChanged<String> onResolve;
  final bool canResolve;
  final ValueChanged<String> onReaction;
  final bool canReact;
  final bool selected;
  final VoidCallback? onAuthorTap;
  final VoidCallback? onReplySelected;

  @override
  State<_CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends State<_CommentItem> {
  static const _replyDistance = 72.0;
  static const _replyThreshold = 52.0;
  static const _systemGestureInset = 28.0;

  double _replyDrag = 0;
  double? _pointerDownGlobalX;
  bool _dragStartedAwayFromSystemEdge = false;
  bool _thresholdFeedbackSent = false;

  void _startReplyDrag(DragStartDetails details) {
    final width = MediaQuery.sizeOf(context).width;
    final globalX = _pointerDownGlobalX ?? details.globalPosition.dx;
    final systemInsets = MediaQuery.systemGestureInsetsOf(context);
    final startInset = systemInsets.left > _systemGestureInset
        ? systemInsets.left
        : _systemGestureInset;
    final endInset = systemInsets.right > _systemGestureInset
        ? systemInsets.right
        : _systemGestureInset;
    _dragStartedAwayFromSystemEdge =
        globalX >= startInset && width - globalX >= endInset;
    _thresholdFeedbackSent = false;
  }

  void _updateReplyDrag(DragUpdateDetails details) {
    if (!_dragStartedAwayFromSystemEdge || widget.onReplySelected == null) {
      return;
    }
    final delta = Directionality.of(context).name == 'ltr'
        ? details.delta.dx
        : -details.delta.dx;
    final next = (_replyDrag + delta).clamp(0.0, _replyDistance);
    if (next == _replyDrag) return;
    setState(() => _replyDrag = next);
    if (!_thresholdFeedbackSent && next >= _replyThreshold) {
      _thresholdFeedbackSent = true;
      unawaited(HapticFeedback.selectionClick());
    } else if (_thresholdFeedbackSent && next < _replyThreshold) {
      _thresholdFeedbackSent = false;
    }
  }

  void _endReplyDrag(DragEndDetails details) {
    if (_dragStartedAwayFromSystemEdge && _replyDrag >= _replyThreshold) {
      widget.onReplySelected?.call();
    }
    _resetReplyDrag();
  }

  void _cancelReplyDrag() => _resetReplyDrag();

  void _resetReplyDrag() {
    _dragStartedAwayFromSystemEdge = false;
    _thresholdFeedbackSent = false;
    if (_replyDrag != 0 && mounted) setState(() => _replyDrag = 0);
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final counts =
        widget.reaction?['counts'] as Map<String, dynamic>? ?? const {};
    final mine = widget.reaction?['mine'] as String?;
    final correction = message.type == 'CORRECTION';
    final pendingForMe =
        correction &&
        widget.correctionForMe &&
        (message.correctionStatus == null ||
            message.correctionStatus == 'PENDING');
    final author = widget.authorRole == null
        ? widget.author
        : '${widget.author}, ${widget.authorRole}';
    final content = switch (message.type) {
      'CORRECTION' =>
        '${context.l.originalMessage}: ${message.content}. ${context.l.roomCorrectedText}: ${message.correctedContent ?? ''}',
      'GIF' => context.l.gif,
      _ => message.content,
    };
    final action = CustomSemanticsAction(label: context.l.commentActions);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '$author. $content',
      hint: context.l.commentActions,
      customSemanticsActions: {action: widget.onOpenActions},
      child: Listener(
        onPointerDown: (event) => _pointerDownGlobalX = event.position.dx,
        onPointerUp: (_) => _pointerDownGlobalX = null,
        onPointerCancel: (_) => _pointerDownGlobalX = null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onLongPress: () {
            widget.onOpenActions();
          },
          onHorizontalDragStart: widget.onReplySelected == null
              ? null
              : _startReplyDrag,
          onHorizontalDragUpdate: widget.onReplySelected == null
              ? null
              : _updateReplyDrag,
          onHorizontalDragEnd: widget.onReplySelected == null
              ? null
              : _endReplyDrag,
          onHorizontalDragCancel: widget.onReplySelected == null
              ? null
              : _cancelReplyDrag,
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              PositionedDirectional(
                start: Space.md,
                child: Opacity(
                  opacity: (_replyDrag / _replyThreshold).clamp(0, 1),
                  child: Icon(
                    Icons.reply,
                    color: context.colors.primary,
                    size: 20,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: _replyDrag == 0
                    ? SadaMotion.duration(context, SadaMotion.fast)
                    : Duration.zero,
                curve: SadaMotion.spatialCurve,
                transform: Matrix4.translationValues(
                  Directionality.of(context).name == 'ltr'
                      ? _replyDrag
                      : -_replyDrag,
                  0,
                  0,
                ),
                decoration: BoxDecoration(
                  color: widget.selected
                      ? context.colors.surfaceContainerHigh
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(SadaRadii.commentBubble),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: Space.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: widget.showAuthor
                            ? Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  key: ValueKey(
                                    'comment-author-avatar-${message.id}',
                                  ),
                                  onTap: widget.onAuthorTap,
                                  customBorder: const CircleBorder(),
                                  child: Center(
                                    child: PersonAvatar(
                                      widget.author,
                                      radius: 16,
                                      imageUrl: widget.participant?.avatarUrl,
                                      imageOrigin: widget.imageOrigin,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.showAuthor)
                              Row(
                                children: [
                                  Flexible(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                      ),
                                      child: TextButton(
                                        key: ValueKey(
                                          'comment-author-name-${message.id}',
                                        ),
                                        onPressed: widget.onAuthorTap,
                                        style: TextButton.styleFrom(
                                          minimumSize: const Size(0, 48),
                                          padding: EdgeInsets.zero,
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          widget.author,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.text.labelLarge,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (widget.authorRole != null) ...[
                                    const SizedBox(width: Space.xs),
                                    Text(
                                      widget.authorRole!,
                                      style: context.text.labelSmall?.copyWith(
                                        color: context.colors.primary,
                                      ),
                                    ),
                                  ],
                                  if (message.pinned) ...[
                                    const SizedBox(width: Space.xs),
                                    Icon(
                                      Icons.push_pin_outlined,
                                      size: 14,
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                  ],
                                ],
                              ),
                            if (message.replyTo != null)
                              if (widget.replyPreview case final preview?)
                                TextButton.icon(
                                  key: ValueKey(
                                    'room-open-original-${message.id}',
                                  ),
                                  onPressed: widget.onOpenOriginal,
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(0, 48),
                                    padding:
                                        const EdgeInsetsDirectional.symmetric(
                                          horizontal: Space.xs,
                                        ),
                                    alignment: AlignmentDirectional.centerStart,
                                  ),
                                  icon: const Icon(Icons.reply, size: 18),
                                  label: Text(
                                    context.l.replyingTo(preview),
                                    maxLines:
                                        SadaLayout.stacksForLargeText(context)
                                        ? null
                                        : 2,
                                    overflow:
                                        SadaLayout.stacksForLargeText(context)
                                        ? null
                                        : TextOverflow.ellipsis,
                                    style: context.text.labelMedium,
                                  ),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.only(top: Space.xs),
                                  child: Text(
                                    context.l.roomOriginalUnavailable,
                                    style: context.text.labelSmall?.copyWith(
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            if (message.type == 'GIF' && !correction)
                              _GifComment(
                                message: message,
                                onOpenActions: widget.onOpenActions,
                              )
                            else
                              InkWell(
                                key: ValueKey(
                                  'room-comment-actions-${message.id}',
                                ),
                                excludeFromSemantics: true,
                                onTap: widget.onOpenActions,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    heightFactor: 1,
                                    child: ExcludeSemantics(
                                      child: correction
                                          ? _CorrectionCard(message: message)
                                          : _MentionText(message: message),
                                    ),
                                  ),
                                ),
                              ),
                            if (message.tip?.isNotEmpty == true && correction)
                              Padding(
                                padding: const EdgeInsets.only(top: Space.xs),
                                child: Text(
                                  message.tip!,
                                  style: context.text.bodySmall?.copyWith(
                                    color: context.colors.onTertiaryContainer,
                                  ),
                                ),
                              ),
                            if (pendingForMe)
                              Wrap(
                                spacing: Space.xs,
                                children: [
                                  TextButton(
                                    onPressed: widget.canResolve
                                        ? () => widget.onResolve('ACCEPTED')
                                        : null,
                                    child: Text(context.l.acceptCorrection),
                                  ),
                                  TextButton(
                                    onPressed: widget.canResolve
                                        ? () => widget.onResolve('DISMISSED')
                                        : null,
                                    child: Text(context.l.dismissCorrection),
                                  ),
                                ],
                              )
                            else if (correction &&
                                message.correctionStatus != null)
                              Padding(
                                padding: const EdgeInsets.only(top: Space.xs),
                                child: Text(
                                  message.correctionStatus == 'ACCEPTED'
                                      ? context.l.correctionAccepted
                                      : message.correctionStatus == 'DISMISSED'
                                      ? context.l.correctionDismissed
                                      : context.l.correctionPending,
                                  style: context.text.labelSmall,
                                ),
                              ),
                            if (widget.translatedText != null)
                              Container(
                                margin: const EdgeInsets.only(top: Space.xs),
                                padding: const EdgeInsets.all(Space.sm),
                                decoration: BoxDecoration(
                                  color: context.colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(
                                    SadaRadii.medium,
                                  ),
                                ),
                                child: Text(widget.translatedText!),
                              ),
                            SadaReactionFeedback(
                              selected: mine,
                              builder: (context, scale) => Wrap(
                                spacing: Space.xs,
                                children: [
                                  for (final entry in counts.entries)
                                    if (entry.value is int &&
                                        (entry.value as int) > 0)
                                      SadaReactionChip(
                                        key: ValueKey(entry.key),
                                        emoji:
                                            _commentReactions[entry.key]?.$1 ??
                                            '✨',
                                        count: entry.value as int,
                                        selected: mine == entry.key,
                                        scale: scale,
                                        onPressed: widget.canReact
                                            ? () => widget.onReaction(entry.key)
                                            : null,
                                      ),
                                  if (mine != null && !counts.containsKey(mine))
                                    ScaleTransition(
                                      scale: scale,
                                      child: Text(
                                        _commentReactions[mine]?.$1 ?? '✨',
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OriginalCommentSheet extends StatelessWidget {
  const _OriginalCommentSheet({
    required this.voice,
    required this.roomId,
    required this.commentId,
    required this.myId,
  });

  final LiveVoice voice;
  final String roomId, commentId, myId;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
      child: ListenableBuilder(
        listenable: voice,
        builder: (context, _) {
          final joined = voice.joined;
          final current = voice.roomId == roomId && joined?.room.id == roomId
              ? joined
              : null;
          final message = current?.messages
              .where((message) => message.id == commentId)
              .firstOrNull;
          final author = message == null
              ? null
              : message.author == myId
              ? context.l.you
              : [...current!.speakers, ...current.audience]
                        .where((speaker) => speaker.id == message.author)
                        .firstOrNull
                        ?.name ??
                    context.l.participant;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.l.originalMessage,
                        style: context.text.titleLarge,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.l.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (message == null)
                Semantics(
                  liveRegion: true,
                  child: Text(context.l.roomOriginalUnavailable),
                )
              else ...[
                Text(author!, style: context.text.labelLarge),
                if (message.type == 'GIF')
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _GifComment(message: message),
                  )
                else if (message.type == 'CORRECTION')
                  _CorrectionCard(message: message)
                else
                  _MentionText(message: message),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class _MentionText extends StatelessWidget {
  const _MentionText({required this.message});
  final RoomMessage message;

  @override
  Widget build(BuildContext context) {
    final mentions = [...message.mentions]
      ..sort((a, b) => a.offset.compareTo(b.offset));
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final mention in mentions) {
      final start = mention.offset;
      final end = start + mention.length;
      if (start < cursor || start < 0 || end > message.content.length) continue;
      spans.add(TextSpan(text: message.content.substring(cursor, start)));
      spans.add(
        TextSpan(
          text: message.content.substring(start, end),
          style: TextStyle(
            color: context.colors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      cursor = end;
    }
    spans.add(TextSpan(text: message.content.substring(cursor)));
    return Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: Text.rich(
        TextSpan(children: spans),
        style: context.text.bodyMedium,
        textDirection: _messageDirection(message.content),
      ),
    );
  }
}

TextDirection _messageDirection(String text) =>
    Bidi.detectRtlDirectionality(text) ? TextDirection.rtl : TextDirection.ltr;

class _CorrectionCard extends StatelessWidget {
  const _CorrectionCard({required this.message});
  final RoomMessage message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: Space.xs),
    padding: const EdgeInsets.all(Space.sm),
    decoration: BoxDecoration(
      color: context.colors.tertiaryContainer,
      borderRadius: BorderRadius.circular(SadaRadii.commentBubble),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.translate, size: 16, color: context.colors.tertiary),
            const SizedBox(width: Space.xs),
            Flexible(
              child: Text(
                context.l.suggestedCorrection,
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text(context.l.originalMessage, style: context.text.labelSmall),
        Text(
          message.content,
          textDirection: _messageDirection(message.content),
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onTertiaryContainer,
            decoration: TextDecoration.lineThrough,
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(context.l.roomCorrectedText, style: context.text.labelSmall),
        Text(
          message.correctedContent ?? '',
          textDirection: _messageDirection(message.correctedContent ?? ''),
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.onTertiaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _GifComment extends StatelessWidget {
  const _GifComment({required this.message, this.onOpenActions});
  final RoomMessage message;
  final VoidCallback? onOpenActions;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(message.content);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'static.klipy.com') {
      return Text(context.l.gifUnavailable);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      if (onOpenActions == null) return Text(context.l.gif);
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: onOpenActions,
          icon: const Icon(Icons.gif_box_outlined),
          label: Text(context.l.gif),
        ),
      );
    }
    final width = (message.width ?? 240).clamp(80, 480).toDouble();
    final height = (message.height ?? 180).clamp(60, 360).toDouble();
    final ratio = (width / height).clamp(0.65, 1.8);
    return Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280, maxHeight: 220),
        child: AspectRatio(
          aspectRatio: ratio,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(SadaRadii.medium),
            child: InkWell(
              onTap: onOpenActions,
              child: Semantics(
                image: true,
                label: context.l.gif,
                child: Image.network(
                  message.content,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: context.colors.surfaceContainerLow,
                    child: Center(child: Text(context.l.gifUnavailable)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _CommentAction {
  copy,
  reply,
  correct,
  translate,
  pin,
  unpin,
  mute,
  unmute,
  delete,
}

class _CommentActionResult {
  const _CommentActionResult.action(this.action) : reaction = null;
  const _CommentActionResult.reaction(this.reaction) : action = null;
  final _CommentAction? action;
  final String? reaction;
}

class _CommentActionsSheet extends StatelessWidget {
  const _CommentActionsSheet({
    required this.author,
    required this.content,
    required this.actions,
    required this.canReact,
    required this.selectedReaction,
  });

  final String author;
  final String content;
  final List<_CommentAction> actions;
  final bool canReact;
  final String? selectedReaction;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            (MediaQuery.sizeOf(context).height -
                    MediaQuery.viewInsetsOf(context).bottom)
                .clamp(0.0, MediaQuery.sizeOf(context).height)
                .toDouble() *
            0.82,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.lg,
          Space.md,
          Space.lg,
          MediaQuery.viewInsetsOf(context).bottom + Space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(author, style: context.text.titleSmall),
            ),
            const SizedBox(height: Space.xs),
            Text(content, maxLines: 4, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Space.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in _commentReactions.entries)
                    IconButton(
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      tooltip: _reactionLabel(context, entry.value.$2),
                      isSelected: entry.key == selectedReaction,
                      style: IconButton.styleFrom(
                        animationDuration: SadaMotion.duration(
                          context,
                          SadaMotion.fast,
                        ),
                        backgroundColor: entry.key == selectedReaction
                            ? context.colors.primaryContainer
                            : null,
                      ).copyWith(shape: SadaShapes.press(context)),
                      onPressed: canReact
                          ? () => Navigator.pop(
                              context,
                              _CommentActionResult.reaction(entry.key),
                            )
                          : null,
                      icon: Text(
                        entry.value.$1,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(),
            for (final action in actions)
              ListTile(
                minTileHeight: 48,
                leading: Icon(_actionIcon(action)),
                title: Text(_actionLabel(context, action)),
                onTap: () =>
                    Navigator.pop(context, _CommentActionResult.action(action)),
              ),
          ],
        ),
      ),
    ),
  );
}

String _actionLabel(BuildContext context, _CommentAction action) =>
    switch (action) {
      _CommentAction.copy => context.l.copyMessage,
      _CommentAction.reply => context.l.reply,
      _CommentAction.correct => context.l.suggestCorrection,
      _CommentAction.translate => context.l.translateComment,
      _CommentAction.pin => context.l.pinChatComment,
      _CommentAction.unpin => context.l.unpinChatComment,
      _CommentAction.mute => context.l.muteInRoomChat,
      _CommentAction.unmute => context.l.unmuteInRoomChat,
      _CommentAction.delete => context.l.deleteChatComment,
    };

IconData _actionIcon(_CommentAction action) => switch (action) {
  _CommentAction.copy => Icons.copy_all_outlined,
  _CommentAction.reply => Icons.reply,
  _CommentAction.correct => Icons.translate,
  _CommentAction.translate => Icons.g_translate,
  _CommentAction.pin || _CommentAction.unpin => Icons.push_pin_outlined,
  _CommentAction.mute || _CommentAction.unmute => Icons.volume_off_outlined,
  _CommentAction.delete => Icons.delete_outline,
};

String _reactionLabel(BuildContext context, String key) => switch (key) {
  'reactionHeart' => context.l.reactionHeart,
  'reactionThumbsUp' => context.l.reactionThumbsUp,
  'reactionLaugh' => context.l.reactionLaugh,
  'reactionClap' => context.l.reactionClap,
  'reactionFire' => context.l.reactionFire,
  'reactionSmile' => context.l.reactionSmile,
  'reactionSparkles' => context.l.reactionSparkles,
  'reactionWow' => context.l.reactionWow,
  'reactionThanks' => context.l.reactionThanks,
  _ => context.l.reactionParty,
};

class _CorrectionDraft {
  const _CorrectionDraft(this.corrected, this.explanation);
  final String corrected;
  final String? explanation;
}

class _CorrectionComposer extends StatefulWidget {
  const _CorrectionComposer({
    required this.original,
    required this.canSubmit,
    required this.onSubmit,
  });
  final String original;
  final bool canSubmit;
  final Future<bool> Function(_CorrectionDraft draft) onSubmit;

  @override
  State<_CorrectionComposer> createState() => _CorrectionComposerState();
}

class _CorrectionComposerState extends State<_CorrectionComposer> {
  late final _corrected = TextEditingController();
  late final _explanation = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _corrected.dispose();
    _explanation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final corrected = _corrected.text.trim();
    if (corrected.isEmpty || !widget.canSubmit || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final submitted = await widget.onSubmit(
      _CorrectionDraft(
        corrected,
        _explanation.text.trim().isEmpty ? null : _explanation.text.trim(),
      ),
    );
    if (!mounted) return;
    if (submitted) {
      Navigator.pop(context);
    } else {
      setState(() {
        _submitting = false;
        _error = context.l.requestFailed;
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
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l.suggestCorrection, style: context.text.titleLarge),
          const SizedBox(height: Space.md),
          Text(context.l.originalMessage, style: context.text.labelMedium),
          const SizedBox(height: Space.xs),
          Text(widget.original),
          const SizedBox(height: Space.md),
          TextField(
            key: const ValueKey('room-correction-text'),
            controller: _corrected,
            autofocus: true,
            maxLength: 500,
            minLines: 1,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: context.l.correctedSentence),
          ),
          const SizedBox(height: Space.sm),
          TextField(
            key: const ValueKey('room-correction-tip'),
            controller: _explanation,
            maxLength: 200,
            minLines: 1,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: context.l.correctionExplanation,
            ),
          ),
          if (_corrected.text.trim().isNotEmpty)
            Container(
              padding: const EdgeInsets.all(Space.md),
              decoration: BoxDecoration(
                color: context.colors.tertiaryContainer,
                borderRadius: BorderRadius.circular(SadaRadii.large),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l.correctionPreview,
                    style: context.text.labelLarge,
                  ),
                  const SizedBox(height: Space.sm),
                  Text(
                    widget.original,
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(_corrected.text, style: context.text.titleMedium),
                ],
              ),
            ),
          const SizedBox(height: Space.md),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: context.colors.error),
                ),
              ),
            ),
          FilledButton(
            onPressed:
                _corrected.text.trim().isEmpty ||
                    !widget.canSubmit ||
                    _submitting
                ? null
                : _submit,
            child: _submitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l.sendCorrection),
          ),
        ],
      ),
    ),
  );
}
