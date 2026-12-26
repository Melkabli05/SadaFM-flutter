import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_text.dart';

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/design_system/language_correction_card.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_correction_composer.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_surface.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_gesture.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_jump.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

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
    this.onOpenFullFeed,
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
  final VoidCallback? onOpenFullFeed;

  @override
  State<RoomComments> createState() => _RoomCommentsState();
}

class _RoomCommentsState extends State<RoomComments> {
  final ScrollController _scrollController = ScrollController();
  late final _commentJump = RoomCommentJump(() {
    if (mounted) setState(() {});
  });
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
      _translations.clear();
      _selectedMessageId = null;
      _commentJump.dispose();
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
    _commentJump.dispose();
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

  Future<void> _openActions(BuildContext anchor, RoomMessage message) async {
    final participant = _participants[message.author];
    setState(() => _selectedMessageId = message.id);
    unawaited(HapticFeedback.lightImpact());
    final roomId = voice.roomId;
    final result = await showRoomCommentActions(
      context: anchor,
      author: message.author == widget.myId
          ? context.l.you
          : participant?.name ?? context.l.participant,
      content: roomCommentPreview(context, message),
      own: message.author == widget.myId,
      actions: _availableActions(message),
      canReact:
          voice.connected && voice.fresh && !voice.busy && !room.chatMuted,
      selectedReaction: _reactionFor(message.id)?['mine'] as String?,
      session: voice,
      sessionIsCurrent: () => roomId != null && voice.roomId == roomId,
    );
    if (!mounted) return;
    setState(() => _selectedMessageId = null);
    if (result == null || voice.roomId != roomId) return;
    // A menu is a snapshot of choices. Recheck the current room, original and
    // permissions after dismissal, before invoking any action.
    final current = _currentComment(message.id);
    if (current == null) {
      _actionUnavailable(context.l.roomOriginalUnavailable);
      return;
    }
    if (result.reaction != null) {
      await HapticFeedback.selectionClick();
      if (mounted) await _react(current, result.reaction!);
      return;
    }
    final action = result.action;
    if (action == null) return;
    if (!_availableActions(current, snapshot: voice.joined).contains(action)) {
      _actionUnavailable(context.l.roomParticipantActionUnavailable);
      return;
    }
    switch (action) {
      case RoomCommentAction.copy:
        await Clipboard.setData(ClipboardData(text: current.content));
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(context.l.copyMessage)));
        }
      case RoomCommentAction.reply:
        widget.onReplySelected?.call(current);
      case RoomCommentAction.correct:
        await _suggestCorrection(current);
      case RoomCommentAction.translate:
        await _translate(current);
      case RoomCommentAction.pin:
        await voice.perform((id) => voice.api.pinComment(id, current.id, true));
      case RoomCommentAction.unpin:
        await voice.perform(
          (id) => voice.api.pinComment(id, current.id, false),
        );
      case RoomCommentAction.mute:
        final confirmed = await confirmAction(
          context,
          context.l.muteInRoomChat,
          description: context.l.muteChatMemberPrompt,
          action: context.l.mute,
        );
        if (confirmed &&
            mounted &&
            _canStillAct(current.id, RoomCommentAction.mute)) {
          await voice.perform(
            (id) => voice.api.muteCommenter(id, current.author, true),
          );
        }
      case RoomCommentAction.unmute:
        await voice.perform(
          (id) => voice.api.muteCommenter(id, current.author, false),
        );
      case RoomCommentAction.report:
        await explainUnavailableRoomCommentReport(context);
      case RoomCommentAction.delete:
        final originalRoomId = room.room.id;
        final confirmed = await confirmAction(
          context,
          context.l.deleteChatComment,
          description: context.l.deleteChatCommentPrompt,
          action: context.l.remove,
          isDestructive: true,
        );
        if (confirmed &&
            mounted &&
            voice.roomId == originalRoomId &&
            _canStillAct(current.id, RoomCommentAction.delete)) {
          await voice.perform((id) => voice.api.deleteComment(id, current.id));
        }
    }
  }

  RoomMessage? _currentComment(String id) {
    final current = voice.joined;
    if (voice.roomId != room.room.id || current?.room.id != room.room.id) {
      return null;
    }
    return current!.messages.where((message) => message.id == id).firstOrNull;
  }

  void _actionUnavailable(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _canStillAct(String id, RoomCommentAction action) {
    final current = _currentComment(id);
    if (current != null &&
        _availableActions(current, snapshot: voice.joined).contains(action)) {
      return true;
    }
    _actionUnavailable(context.l.roomParticipantActionUnavailable);
    return false;
  }

  List<RoomCommentAction> _availableActions(
    RoomMessage message, {
    JoinedRoom? snapshot,
  }) {
    final current = snapshot ?? room;
    return [
      if (widget.onReplySelected != null && !current.chatMuted)
        RoomCommentAction.reply,
      if (voice.connected &&
          voice.fresh &&
          !voice.busy &&
          message.type == 'TEXT' &&
          !current.chatMuted)
        RoomCommentAction.correct,
      if (message.author != widget.myId) RoomCommentAction.report,
      if (voice.connected &&
          voice.fresh &&
          !voice.busy &&
          message.type != 'GIF')
        RoomCommentAction.translate,
      RoomCommentAction.copy,
      if (voice.connected &&
          voice.fresh &&
          !voice.busy &&
          current.canManage) ...[
        message.pinned ? RoomCommentAction.unpin : RoomCommentAction.pin,
        if (message.author != current.hostId)
          current.mutedCommenters.contains(message.author)
              ? RoomCommentAction.unmute
              : RoomCommentAction.mute,
      ],
      if (voice.connected &&
          voice.fresh &&
          !voice.busy &&
          current.role == 'HOST')
        RoomCommentAction.delete,
    ];
  }

  Future<void> _react(RoomMessage message, String reaction) async {
    if (!voice.connected ||
        !voice.fresh ||
        voice.busy ||
        voice.joined?.chatMuted != false ||
        _currentComment(message.id) == null) {
      _actionUnavailable(context.l.roomParticipantActionUnavailable);
      return;
    }
    final current = _reactionFor(message.id, snapshot: voice.joined);
    await voice.perform(
      (id) => voice.api.react(
        id,
        message.id,
        current?['mine'] == reaction ? null : reaction,
      ),
    );
  }

  Future<void> _suggestCorrection(RoomMessage original) async {
    final roomId = room.room.id;
    bool canSubmit() {
      final current = voice.joined;
      return voice.roomId == roomId &&
          voice.connected &&
          voice.fresh &&
          !voice.busy &&
          current != null &&
          !current.chatMuted &&
          current.messages.any(
            (message) => message.id == original.id && message.type == 'TEXT',
          );
    }

    await showRoomSessionSheet<void>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (_) => ListenableBuilder(
        listenable: voice,
        builder: (context, _) => RoomCorrectionComposer(
          original: original.content,
          canSubmit: canSubmit(),
          onSubmit: (draft) async {
            if (!canSubmit()) return false;
            return voice.perform(
              (id) => voice.api.comment(
                id,
                type: 'CORRECTION',
                content: original.content,
                correctedContent: draft.corrected,
                tip: draft.explanation,
                replyTo: original.id,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _translate(RoomMessage message) async {
    if (widget.nativeLanguage.isEmpty ||
        !voice.connected ||
        !voice.fresh ||
        voice.busy) {
      return;
    }
    try {
      final response = await voice.api.translateComment(
        room.room.id,
        message.id,
        widget.nativeLanguage,
      );
      final payload = response.data as Map<String, dynamic>;
      final text = payload['translatedText'] as String?;
      if (!mounted || _currentComment(message.id) == null) return;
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
    if (!voice.connected || !voice.fresh || voice.busy) return;
    final roomId = room.room.id;
    final confirmed = await confirmAction(
      context,
      status == 'ACCEPTED'
          ? context.l.acceptCorrection
          : context.l.dismissCorrection,
      description: context.l.resolveCorrectionPrompt,
      action: status == 'ACCEPTED' ? context.l.accept : context.l.dismiss,
    );
    if (!confirmed || !mounted || voice.roomId != roomId) return;
    final current = voice.joined?.messages
        .where((comment) => comment.id == message.id)
        .firstOrNull;
    if (current != null &&
        (current.correctionStatus == null ||
            current.correctionStatus == 'PENDING') &&
        _correctionForMe(current)) {
      await voice.perform(
        (id) => voice.api.resolveCorrection(id, current.id, status),
      );
    }
  }

  Map<String, RoomSpeaker> get _participants => {
    for (final participant in [...room.speakers, ...room.audience])
      participant.id: participant,
  };

  Map<String, dynamic>? _reactionFor(String commentId, {JoinedRoom? snapshot}) {
    final reactions =
        (snapshot ?? room).snapshot['chat']['reactions'] as List? ?? const [];
    for (final raw in reactions) {
      if (raw is Map<String, dynamic> && raw['commentId'] == commentId) {
        return raw;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = room.messages;
    final byId = {for (final message in snapshot) message.id: message};
    _commentJump.retain(byId.keys);
    final messages = snapshot
        .where((message) => !_deferredLatest.contains(message.id))
        .toList();
    if (!widget.expanded) {
      final visibleCount = (widget.maxVisibleComments ?? 3).clamp(
        0,
        snapshot.length,
      );
      final start = snapshot.length - visibleCount;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = start; index < snapshot.length; index++)
            _buildItem(context, snapshot, byId, index),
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
    final feed = Stack(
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
            scrollCacheExtent: _commentJump.scrollCacheExtent,
            keyboardDismissBehavior: roomCommentKeyboardDismissBehavior(
              context,
            ),
            padding: const EdgeInsetsDirectional.only(
              top: Space.xs,
              bottom: Space.sm,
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
    final pinned = snapshot.where((message) => message.pinned).lastOrNull;
    return LayoutBuilder(
      builder: (context, bounds) {
        final rowBudget = MediaQuery.textScalerOf(context).scale(16) * 4 + 96;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pinned != null && bounds.maxHeight >= rowBudget)
              Material(
                color: context.colors.surfaceContainerLow,
                shape: SadaShapes.expressiveSurface,
                child: ListTile(
                  key: const ValueKey('room-pinned-spotlight'),
                  dense: true,
                  minTileHeight: Space.xxxxl,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                  ),
                  leading: Icon(
                    Icons.push_pin_outlined,
                    color: context.colors.primary,
                    size: 20,
                  ),
                  title: Text(
                    context.l.roomPinnedComment,
                    style: context.text.labelMedium?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
                  subtitle: Text(
                    roomCommentPreview(context, pinned),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.arrow_outward, size: 18),
                  onTap: () {
                    if (_deferredLatest.contains(pinned.id)) {
                      setState(() => _deferredLatest.remove(pinned.id));
                    }
                    _commentJump.reveal(context, _scrollController, pinned.id);
                  },
                ),
              ),
            Expanded(child: feed),
          ],
        );
      },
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
          : participant?.name ?? context.l.participant,
      authorRole: _authorRole(message),
      showAuthor: _showAuthor(messages, index),
      replyPreview: original == null
          ? null
          : roomCommentPreview(context, original),
      onOpenOriginal: original == null
          ? null
          : () {
              if (_deferredLatest.contains(original.id)) {
                setState(() => _deferredLatest.remove(original.id));
              }
              _commentJump.reveal(
                context,
                _scrollController,
                original.id,
                openFeed: widget.expanded ? null : widget.onOpenFullFeed,
              );
            },
      jumpAnchor: _commentJump.anchor(message.id),
      jumpHighlighted: _commentJump.highlighted == message.id,
      correctionForMe: _correctionForMe(message),
      reaction: _reactionFor(message.id),
      viewerId: widget.myId,
      translatedText: _translations[message.id],
      onOpenActions: (anchor) => _openActions(anchor, message),
      onResolve: (status) => _resolveCorrection(message, status),
      canResolve: voice.connected && voice.fresh && !voice.busy,
      onReaction: (reaction) => _react(message, reaction),
      canReact:
          voice.connected && voice.fresh && !voice.busy && !room.chatMuted,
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

class _CommentItem extends StatelessWidget {
  const _CommentItem({
    required this.message,
    required this.participant,
    required this.imageOrigin,
    required this.author,
    required this.authorRole,
    required this.showAuthor,
    required this.replyPreview,
    required this.onOpenOriginal,
    required this.jumpAnchor,
    required this.jumpHighlighted,
    required this.correctionForMe,
    required this.reaction,
    required this.viewerId,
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
  final Key jumpAnchor;
  final bool jumpHighlighted;
  final bool correctionForMe;
  final Map<String, dynamic>? reaction;
  final String viewerId;
  final String? translatedText;
  final ValueChanged<BuildContext> onOpenActions;
  final ValueChanged<String> onResolve;
  final bool canResolve;
  final ValueChanged<String> onReaction;
  final bool canReact;
  final bool selected;
  final VoidCallback? onAuthorTap;
  final VoidCallback? onReplySelected;

  @override
  Widget build(BuildContext context) {
    final counts = reaction?['counts'] as Map<String, dynamic>? ?? const {};
    final mine = reaction?['mine'] as String?;
    final correction = message.type == 'CORRECTION';
    final status = switch (message.correctionStatus) {
      'ACCEPTED' => CorrectionStatus.accepted,
      'DISMISSED' => CorrectionStatus.dismissed,
      _ => CorrectionStatus.pending,
    };
    final pendingForMe =
        correction &&
        correctionForMe &&
        (message.correctionStatus == null ||
            message.correctionStatus == 'PENDING');
    final spokenAuthor = authorRole == null ? author : '$author, $authorRole';
    final content = switch (message.type) {
      'CORRECTION' => [
        '${context.l.originalMessage}: ${message.content}',
        '${context.l.roomCorrectedText}: ${message.correctedContent ?? ''}',
        if (message.tip?.isNotEmpty == true) message.tip!,
        if (message.correctionStatus == 'PENDING' && !pendingForMe)
          context.l.correctionPending,
        if (status == CorrectionStatus.accepted) context.l.correctionAccepted,
        if (status == CorrectionStatus.dismissed) context.l.correctionDismissed,
      ].join('. '),
      'GIF' => context.l.gif,
      _ => message.content,
    };
    final inlineAuthor =
        showAuthor &&
        !correction &&
        message.type == 'TEXT' &&
        MediaQuery.sizeOf(context).width < 600 &&
        !message.pinned &&
        authorRole == null;
    final profileLabel = context.l.roomParticipantDetails(author);
    final avatar = PersonAvatar(
      author,
      radius: 16,
      imageUrl: participant?.avatarUrl,
      imageOrigin: imageOrigin,
    );
    // Keep both familiar pointer targets, but a single accessible profile
    // action when the author is also presented as a separate name button.
    final authorAvatar = onAuthorTap == null
        ? Center(child: avatar)
        : Semantics(
            label: inlineAuthor ? profileLabel : null,
            button: inlineAuthor ? true : null,
            child: Tooltip(
              message: profileLabel,
              excludeFromSemantics: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('comment-author-avatar-${message.id}'),
                  onTap: onAuthorTap,
                  excludeFromSemantics: !inlineAuthor,
                  canRequestFocus: inlineAuthor,
                  customBorder: const CircleBorder(),
                  child: Center(child: avatar),
                ),
              ),
            ),
          );
    return RoomCommentGesture(
      key: jumpAnchor,
      jumpHighlighted: jumpHighlighted,
      label: [
        spokenAuthor,
        if (message.pinned) context.l.roomPinnedComment,
        content,
      ].join('. '),
      onOpenActions: () => onOpenActions(context),
      onReplySelected: onReplySelected,
      selected: selected,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          bottom: showAuthor ? Space.xs : Space.xxs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: Space.xxxxl,
              height: showAuthor ? Space.xxxxl : 0,
              child: showAuthor ? authorAvatar : null,
            ),
            const SizedBox(width: Space.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showAuthor && !inlineAuthor)
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: Space.xs,
                      runSpacing: Space.xxs,
                      children: [
                        if (onAuthorTap == null)
                          Text(
                            author,
                            style: context.text.roomPersonName?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else
                          Tooltip(
                            message: profileLabel,
                            child: TextButton(
                              key: ValueKey(
                                'comment-author-name-${message.id}',
                              ),
                              onPressed: onAuthorTap,
                              style: TextButton.styleFrom(
                                minimumSize: const Size.square(Space.xxxxl),
                                padding: const EdgeInsetsDirectional.only(
                                  end: Space.xs,
                                ),
                                alignment: AlignmentDirectional.centerStart,
                                tapTargetSize: MaterialTapTargetSize.padded,
                                visualDensity: VisualDensity.standard,
                              ),
                              child: Text(
                                author,
                                style: context.text.roomPersonName?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        if (authorRole != null)
                          Text(
                            authorRole!,
                            style: context.text.labelSmall?.copyWith(
                              color: context.colors.primary,
                            ),
                          ),
                        if (message.pinned)
                          ExcludeSemantics(
                            child: Icon(
                              Icons.push_pin_outlined,
                              size: 14,
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  if (message.replyTo != null)
                    if (replyPreview case final preview?)
                      RoomCommentQuoteButton(
                        key: ValueKey('room-open-original-${message.id}'),
                        onPressed: onOpenOriginal,
                        preview: preview,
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
                      onOpenActions: () => onOpenActions(context),
                    )
                  else if (!correction)
                    RoomCommentBubble(
                      key: ValueKey('room-comment-actions-${message.id}'),
                      continued: !showAuthor,
                      onTap: () => onOpenActions(context),
                      child: ExcludeSemantics(
                        child: RoomMentionText(
                          text: message.content,
                          authorLabel: inlineAuthor ? author : null,
                          mentions: message.mentions,
                          viewerId: viewerId,
                        ),
                      ),
                    )
                  else
                    InkWell(
                      key: ValueKey('room-comment-actions-${message.id}'),
                      excludeFromSemantics: true,
                      onTap: () => onOpenActions(context),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          heightFactor: 1,
                          child: ExcludeSemantics(
                            child: LanguageCorrectionCard(
                              original: message.content,
                              eventAt: message.createdAt,
                              corrected: message.correctedContent ?? '',
                              tip: message.tip,
                              status: status,
                              showPending:
                                  message.correctionStatus == 'PENDING' &&
                                  !pendingForMe,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (pendingForMe)
                    Wrap(
                      spacing: Space.xs,
                      children: [
                        TextButton(
                          onPressed: canResolve
                              ? () => onResolve('ACCEPTED')
                              : null,
                          child: Text(context.l.acceptCorrection),
                        ),
                        TextButton(
                          onPressed: canResolve
                              ? () => onResolve('DISMISSED')
                              : null,
                          child: Text(context.l.dismissCorrection),
                        ),
                      ],
                    ),
                  if (translatedText != null)
                    Container(
                      margin: const EdgeInsets.only(top: Space.xs),
                      padding: const EdgeInsets.all(Space.sm),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(SadaRadii.medium),
                      ),
                      child: Text(translatedText!),
                    ),
                  SadaReactionFeedback(
                    selected: mine,
                    builder: (context, scale) => Wrap(
                      spacing: Space.xs,
                      children: [
                        for (final entry in counts.entries)
                          if (entry.value is int && (entry.value as int) > 0)
                            SadaReactionChip(
                              key: ValueKey(entry.key),
                              emoji: roomCommentReactions[entry.key] ?? '✨',
                              count: entry.value as int,
                              selected: mine == entry.key,
                              scale: scale,
                              onPressed: canReact
                                  ? () => onReaction(entry.key)
                                  : null,
                            ),
                        if (mine != null && !counts.containsKey(mine))
                          ScaleTransition(
                            scale: scale,
                            child: Text(roomCommentReactions[mine] ?? '✨'),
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
    );
  }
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
