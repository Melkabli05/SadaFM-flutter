import 'dart:async';

import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_bar.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:flutter/services.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/demo_room_comment_tile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_correction_composer.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_room_dock.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_jump.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_launcher.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_gif_picker.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';

class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  late final RoomMentionController draft;
  final commentsScroll = ScrollController();
  final commentFocus = FocusNode(debugLabel: 'Preview room comment');
  late final _commentJump = RoomCommentJump(() {
    if (mounted) setState(() {});
  });
  String? replyToId;
  bool commentsVisible = true;
  (String, String)? _lastReaction;
  bool _reactionsOpen = false;
  final Object _reactionTrayGroup = Object();

  void _closeReactions() {
    if (_reactionsOpen) setState(() => _reactionsOpen = false);
  }

  void _toggleReactions() => setState(() => _reactionsOpen = !_reactionsOpen);

  Widget _reactionStrip() => TapRegion(
    groupId: _reactionTrayGroup,
    onTapOutside: (_) => _closeReactions(),
    child: RoomReactionStrip(onReaction: _sendRoomReaction),
  );
  Timer? _reactionExpiry;
  int _reactionSequence = 0;

  @override
  void initState() {
    super.initState();
    final session = ref.read(roomSessionProvider);
    final current = session.room?.id == widget.id;
    draft =
        RoomMentionController(
          text: current ? session.draft : '',
          mentions: current ? session.draftMentions : const [],
        )..addListener(() {
          final controller = ref.read(roomSessionProvider.notifier);
          controller.saveDraft(draft.text, mentions: draft.mentions);
        });
  }

  @override
  void dispose() {
    _reactionExpiry?.cancel();
    draft.dispose();
    _commentJump.dispose();
    commentsScroll.dispose();
    commentFocus.dispose();
    super.dispose();
  }

  void send() {
    if (ref
        .read(roomSessionProvider.notifier)
        .comment(
          draft.text,
          replyTo: replyToId,
          mentions: draft.mentionsForTrimmedText,
        )) {
      setState(() => replyToId = null);
      draft.clear();
      _scrollToLatest();
    }
  }

  void _replyTo(DemoRoomComment comment) {
    setState(() {
      replyToId = comment.id;
    });
    commentFocus.requestFocus();
  }

  Future<void> _commentActions(
    BuildContext anchor,
    DemoRoomComment comment,
  ) async {
    final id = comment.id!;
    final session = ref.read(roomSessionProvider);
    final controller = ref.read(roomSessionProvider.notifier);
    final currentRoom = session.room;
    if (currentRoom == null) return;
    final label = comment.gif == null ? comment.text : context.l.gif;
    final action = await showRoomCommentActions(
      context: anchor,
      author: comment.author,
      content: label,
      own: comment.author == currentRoom.viewer,
      actions: [
        RoomCommentAction.reply,
        RoomCommentAction.copy,
        if (comment.gif == null && comment.corrected == null)
          RoomCommentAction.correct,
        if (comment.author != currentRoom.viewer) RoomCommentAction.report,
        if (currentRoom.owned) RoomCommentAction.delete,
      ],
      canReact: true,
      selectedReaction: session.myReactions[id],
    );
    if (!mounted ||
        action == null ||
        ref.read(roomSessionProvider).room?.id != currentRoom.id) {
      return;
    }
    if (action.reaction case final reaction?) {
      controller.reactToComment(id, reaction);
      return;
    }
    switch (action.action) {
      case RoomCommentAction.reply:
        _replyTo(comment);
      case RoomCommentAction.copy:
        await Clipboard.setData(
          ClipboardData(text: comment.gif?.title ?? comment.text),
        );
      case RoomCommentAction.correct:
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: false,
          shape: SadaShapes.sheet,
          sheetAnimationStyle: SadaMotion.controlSheet(context),
          builder: (_) => RoomCorrectionComposer(
            original: comment.text,
            canSubmit: true,
            onSubmit: (value) async =>
                ref.read(roomSessionProvider).room?.id == currentRoom.id &&
                controller.addCorrection(
                  id,
                  value.corrected,
                  value.explanation,
                ),
          ),
        );
        if (mounted) _scrollToLatest();
      case RoomCommentAction.delete:
        final confirmed = await confirmAction(
          context,
          context.l.deleteChatComment,
          description: context.l.deleteChatCommentPrompt,
          action: context.l.remove,
          isDestructive: true,
        );
        if (confirmed &&
            mounted &&
            ref.read(roomSessionProvider).room?.id == currentRoom.id) {
          controller.deleteComment(id);
          if (replyToId == id) setState(() => replyToId = null);
        }
      case RoomCommentAction.report:
        await explainUnavailableRoomCommentReport(context);
      default:
        break;
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !commentsScroll.hasClients) return;
      final duration = SadaMotion.duration(context, SadaMotion.fast);
      final end = commentsScroll.position.maxScrollExtent;
      if (duration == Duration.zero) {
        commentsScroll.jumpTo(end);
      } else {
        commentsScroll.animateTo(
          end,
          duration: duration,
          curve: SadaMotion.effectsCurve,
        );
      }
    });
  }

  Future<void> chooseActivity() async {
    final room = ref.read(roomSessionProvider).room;
    if (room == null || !room.owned || room.id != widget.id) return;
    final selected = await showActivityLauncher(
      context,
      language: room.language,
    );
    if (mounted &&
        selected != null &&
        ref.read(roomSessionProvider).room?.id == room.id) {
      ref.read(roomSessionProvider.notifier).preview(selected);
    }
  }

  Future<void> _showPreviewGifPicker() async {
    final picked = await showModalBottomSheet<RoomGif>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      shape: SadaShapes.sheet,
      sheetAnimationStyle: SadaMotion.controlSheet(context),
      builder: (_) => const RoomGifPicker.offline(),
    );
    if (!mounted ||
        picked == null ||
        ref.read(roomSessionProvider).room?.id != widget.id) {
      return;
    }
    if (ref
        .read(roomSessionProvider.notifier)
        .commentGif(picked, replyTo: replyToId)) {
      setState(() => replyToId = null);
      _scrollToLatest();
    }
  }

  void _sendRoomReaction((String, String) reaction) {
    if (ref.read(roomSessionProvider).room?.id != widget.id) return;
    _reactionExpiry?.cancel();
    setState(() {
      _reactionsOpen = false;
      _lastReaction = reaction;
      _reactionSequence++;
    });
    _reactionExpiry = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _lastReaction = null);
    });
  }

  Future<bool> _confirmDiscardDraftIfNeeded() async {
    if (draft.text.trim().isEmpty) return true;
    return confirmAction(
      context,
      'You have an unsent comment. Discard it and leave?',
      action: 'Discard & leave',
      isDestructive: true,
    );
  }

  void _exitRoom() {
    ref.read(roomSessionProvider.notifier).leave();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/rooms');
    }
  }

  Future<void> _handleLeaveTap({
    required bool canHost,
    required bool onStage,
    required VoidCallback onLeaveStage,
  }) async {
    // Hosting: clearly label destructive room termination and confirm it.
    if (canHost) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                ListTile(
                  shape: SadaShapes.large,
                  leading: Icon(
                    Icons.call_end_outlined,
                    color: context.colors.error,
                  ),
                  title: Text(
                    'End room for everyone',
                    style: TextStyle(color: context.colors.error),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'end'),
                ),
                ListTile(
                  shape: SadaShapes.large,
                  leading: const Icon(Icons.close),
                  title: Text(context.l.cancel),
                  onTap: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          ),
        ),
      );
      if (choice != 'end' || !mounted) return;
      final confirmed = await confirmAction(
        context,
        'This will disconnect everyone in the room.',
        action: 'End room for everyone',
        isDestructive: true,
      );
      if (!confirmed || !mounted) return;
      if (!await _confirmDiscardDraftIfNeeded() || !mounted) return;
      if (ref.read(roomSessionProvider).room?.id == widget.id) _exitRoom();
      return;
    }

    // On stage (speaker): safer "Leave stage · Keep listening" first.
    if (onStage) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                ListTile(
                  shape: SadaShapes.large,
                  tileColor: context.colors.surfaceContainer,
                  leading: const Icon(roomBackToAudienceIcon),
                  title: Text(context.l.roomBackToAudience),
                  onTap: () => Navigator.pop(sheetContext, 'stage'),
                ),
                ListTile(
                  shape: SadaShapes.large,
                  leading: const Icon(Icons.call_end_outlined),
                  title: const Text('Leave room'),
                  onTap: () => Navigator.pop(sheetContext, 'room'),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || ref.read(roomSessionProvider).room?.id != widget.id) {
        return;
      }
      if (choice == 'stage') {
        onLeaveStage();
      } else if (choice == 'room') {
        if (!await _confirmDiscardDraftIfNeeded() || !mounted) return;
        _exitRoom();
      }
      return;
    }

    // Listening: ask only if there is an unsent draft; otherwise leave directly.
    if (!await _confirmDiscardDraftIfNeeded() || !mounted) return;
    if (ref.read(roomSessionProvider).room?.id == widget.id) _exitRoom();
  }

  Widget _buildDiscussionHeader(
    BuildContext context, {
    required bool hasActivity,
  }) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(context.l.roomComments, style: context.text.titleMedium),
        ),
      ),
      if (hasActivity && commentsVisible)
        TextButton(
          onPressed: () => setState(() => commentsVisible = false),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Hide comments'),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope<Object?>(
      canPop: !keyboard && !_reactionsOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_reactionsOpen) {
          _closeReactions();
        } else if (keyboard) {
          dismissRoomKeyboard();
        }
      },
      child: RoomKeyboardOutsideTap(
        enabled: keyboard,
        editorFocus: commentFocus,
        child: _buildRoom(context, keyboard: keyboard),
      ),
    );
  }

  Widget _buildRoom(BuildContext context, {required bool keyboard}) {
    final session = ref.watch(roomSessionProvider);
    final room = session.room;
    final activity = session.activity;
    final activityLabel = switch (activity) {
      DemoActivity.quiz => context.l.quiz,
      DemoActivity.wordClue => context.l.wordClue,
      DemoActivity.hotSeat => context.l.hotSeat,
      DemoActivity.twoTruths => context.l.twoTruths,
      DemoActivity.storyChain => context.l.storyChain,
      DemoActivity.poll => context.l.poll,
      null => '',
    };
    if (room == null || room.id != widget.id) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyContent(
          icon: Icons.headphones,
          text: context.l.roomUnavailable,
        ),
      );
    }

    final controller = ref.read(roomSessionProvider.notifier);
    final self = ref.watch(profileProvider).name;
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 768;
    final isShortLandscape = size.width >= 576 && size.height <= 500;
    final tightKeyboard = !roomHeaderFitsWithKeyboard(context);
    final compactStage = !isWide && SadaLayout.stacksForLargeText(context);
    final canHost = room.owned;
    final stageAction = switch ((
      session.onStage,
      session.invited,
      room.canManage,
      session.hasSeat,
    )) {
      (false, true, _, _) => (
        label: context.l.acceptInvite,
        icon: roomJoinStageIcon,
        press: session.hasSeat ? controller.joinStage : null,
      ),
      (false, false, true, true) => (
        label: context.l.joinStage,
        icon: roomJoinStageIcon,
        press: controller.joinStage,
      ),
      (false, false, true, false) => (
        label: context.l.stageAtCapacity,
        icon: Icons.groups_outlined,
        press: null,
      ),
      _ => null,
    };
    final stageBanner =
        session.invited || (stageAction != null && !session.hasSeat)
        ? Row(
            children: [
              Expanded(
                child: Text(
                  session.hasSeat
                      ? context.l.acceptInvite
                      : context.l.stageAtCapacity,
                  style: context.text.labelMedium,
                ),
              ),
              if (session.invited)
                TextButton(
                  onPressed: controller.declineInvite,
                  child: Text(context.l.decline),
                ),
            ],
          )
        : null;
    final returnToAudience = session.onStage && !canHost
        ? controller.leaveStage
        : null;
    final hasActivity = activity != null;
    final showCommentsInline = hasActivity && !commentsVisible;

    final stageSummary = ParticipantStage(
      room: room,
      session: session,
      compact: true,
      summaryOnly: true,
    );
    Widget stageContent({
      required bool compact,
      required bool allowExpansion,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!keyboard)
          if (distinctRoomTopic(room.topic) case final topic?)
            RoomTopicCue(topic),
        ParticipantStage(
          room: room,
          session: session,
          compact: compact,
          allowExpansion: allowExpansion,
        ),
        if (hasActivity && !keyboard)
          ListTile(
            leading: const SadaAccentIcon(
              icon: Icons.games_outlined,
              accent: SadaAccent.lavender,
            ),
            title: Text(
              activityLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: canHost
                ? IconButton(
                    tooltip: context.l.endPreview,
                    onPressed: controller.endPreview,
                    icon: const Icon(Icons.close),
                  )
                : null,
          ),
      ],
    );
    final stagePane = LayoutBuilder(
      builder: (context, bounds) {
        if (keyboard && bounds.maxHeight < 64) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.all(Space.sm),
          child:
              bounds.maxHeight > 420 && !SadaLayout.stacksForLargeText(context)
              ? stageContent(compact: compactStage, allowExpansion: false)
              : stageSummary,
        );
      },
    );

    final visibleComments = session.visibleComments.toList();
    final byId = {for (final comment in visibleComments) ?comment.id: comment};
    _commentJump.retain(byId.keys);
    final reply = byId[replyToId];
    final mentionBar = RoomMentionBar(
      key: ValueKey((room.id, room.viewer)),
      controller: draft,
      focusNode: commentFocus,
      participants: [
        for (final name in {...session.speakers, ...session.listeners})
          RoomSpeaker(name, name, demoAvatarFor(name)),
      ],
      myId: room.viewer,
      replyAuthorId: reply?.author,
      recentAuthors: visibleComments.reversed.map((comment) => comment.author),
    );
    final replyBanner = reply == null
        ? const SizedBox.shrink()
        : RoomCommentReplyBanner(
            preview: reply.gif == null ? reply.text : context.l.gif,
            compact: keyboard,
            onClear: () => setState(() => replyToId = null),
          );
    final commentsList = [
      if (visibleComments.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.sm),
          child: Text(context.l.noComments, style: context.text.bodySmall),
        ),
      for (final comment in visibleComments)
        DemoRoomCommentTile(
          comment,
          key: ValueKey('preview-room-comment-item-${comment.id}'),
          original: byId[comment.replyTo],
          jumpAnchor: _commentJump.anchor(comment.id!),
          jumpHighlighted: _commentJump.highlighted == comment.id,
          onOpenOriginal: byId.containsKey(comment.replyTo)
              ? () => _commentJump.reveal(
                  context,
                  commentsScroll,
                  comment.replyTo!,
                )
              : null,
          authorOverride: comment.id?.startsWith('local-') == true
              ? self
              : null,
          onReply: () => _replyTo(comment),
          onActions: (anchor) => _commentActions(anchor, comment),
          onReaction: (reaction) =>
              controller.reactToComment(comment.id!, reaction),
          myReaction: session.myReactions[comment.id],
        ),
    ];
    Widget commentsPane() => ListView(
      key: const ValueKey('preview-room-comments-scroll'),
      controller: commentsScroll,
      scrollCacheExtent: _commentJump.scrollCacheExtent,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      children: commentsList,
    );

    final dock = Material(
      color: context.colors.surface,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SadaBreakpoints.contentMaxWidth,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              Space.sm,
              Space.xs,
              Space.sm,
              keyboard ? Space.xs : Space.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                if (showCommentsInline && !keyboard)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => setState(() => commentsVisible = true),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text('Show comments'),
                    ),
                  ),
                if (_reactionsOpen) _reactionStrip(),
                replyBanner,
                mentionBar,
                LiveRoomDock(
                  focusNode: commentFocus,
                  fieldKey: ValueKey('preview-room-comment-${room.id}'),
                  controller: draft,
                  onSend: send,
                  onStage: session.onStage,
                  muted: session.muted,
                  handRaised: session.handRaised,
                  onToggleMic: controller.toggleMic,
                  onToggleHand: controller.raiseHand,
                  onReturnToAudience: returnToAudience,
                  showStartAction: true,
                  handOnly: keyboard,
                  keyboardOpen: keyboard,
                  contextBanner: stageBanner,
                  participationOverride: stageAction == null
                      ? null
                      : SizedBox(
                          height: 48,
                          width: 48,
                          child: RoomParticipationButton(
                            label: stageAction.label,
                            icon: stageAction.icon,
                            onPressed: stageAction.press,
                            attention: session.invited,
                            prominent: !session.invited && session.hasSeat,
                            onAccentSurface: true,
                          ),
                        ),
                  onOpenGames: canHost && !keyboard ? chooseActivity : null,
                  onOpenReactions: _toggleReactions,
                  reactionsOpen: _reactionsOpen,
                  onOpenGif: _showPreviewGifPicker,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final mobileDock = TapRegion(groupId: _reactionTrayGroup, child: dock);

    final header = roomHeaderBar(
      context,
      title: RoomHeaderTitle(
        title: room.title,
        language: room.language,
        count: room.count,
        demo: true,
      ),
      onMinimize: () => context.canPop() ? context.pop() : context.go('/rooms'),
      actions: [
        RoomHeaderButton(
          key: const ValueKey('room-leave-dock-button'),
          kind: RoomHeaderAction.leave,
          onPressed: () => _handleLeaveTap(
            canHost: canHost,
            onStage: session.onStage,
            onLeaveStage: controller.leaveStage,
          ),
        ),
      ],
    );

    // Wide (tablet/desktop >= 768px): separate control rail + dedicated chat pane.
    if (isWide) {
      final ocean = SadaAccent.ocean.colors(context.colors);
      final isLive = session.onStage && !session.muted;
      final mic = RoomParticipationButton(
        label: isLive ? context.l.mute : context.l.unmute,
        icon: isLive ? Icons.mic : Icons.mic_off_outlined,
        onPressed: controller.toggleMic,
        toggled: isLive,
        onAccentSurface: true,
      );
      return Scaffold(
        appBar: tightKeyboard ? null : header,
        body: SafeArea(
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Expanded(child: stagePane),
                    Material(
                      color: ocean.container,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.md,
                          vertical: Space.sm,
                        ),
                        child: Builder(
                          builder: (context) {
                            final controls = Wrap(
                              textDirection: session.onStage
                                  ? TextDirection.ltr
                                  : null,
                              spacing: Space.sm,
                              runSpacing: Space.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (stageAction != null)
                                  SizedBox(
                                    height: Space.xxxxl,
                                    width: session.invited || !session.hasSeat
                                        ? null
                                        : Space.xxxxl,
                                    child: RoomParticipationButton(
                                      label: stageAction.label,
                                      icon: stageAction.icon,
                                      onPressed: stageAction.press,
                                      attention: session.invited,
                                      prominent:
                                          !session.invited && session.hasSeat,
                                      showLabel:
                                          session.invited || !session.hasSeat,
                                      onAccentSurface: true,
                                    ),
                                  )
                                else if (!session.onStage)
                                  FilledButton.icon(
                                    onPressed: controller.raiseHand,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.square(48),
                                      backgroundColor:
                                          context.colors.surfaceContainerLowest,
                                      foregroundColor: context.colors.onSurface,
                                    ),
                                    icon: Icon(
                                      session.handRaised
                                          ? Icons.back_hand
                                          : Icons.back_hand_outlined,
                                    ),
                                    label: Text(
                                      session.handRaised
                                          ? context.l.cancelHand
                                          : context.l.raiseHand,
                                    ),
                                  ),
                                if (returnToAudience != null)
                                  RoomReturnToAudienceButton(
                                    onPressed: returnToAudience,
                                  ),
                                if (session.invited)
                                  TextButton(
                                    onPressed: controller.declineInvite,
                                    child: Text(context.l.decline),
                                  ),
                                if (canHost)
                                  OutlinedButton.icon(
                                    onPressed: chooseActivity,
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                    ),
                                    icon: const Icon(
                                      Icons.sports_esports_outlined,
                                    ),
                                    label: Text(context.l.activities),
                                  ),
                                TapRegion(
                                  groupId: _reactionTrayGroup,
                                  child: RoomReactionShortcut(
                                    onPressed: _toggleReactions,
                                    selected: _reactionsOpen,
                                  ),
                                ),
                              ],
                            );
                            if (!session.onStage) return controls;
                            return Row(
                              textDirection: TextDirection.ltr,
                              spacing: Space.sm,
                              children: [
                                Expanded(child: controls),
                                SizedBox.square(
                                  dimension: Space.xxxxl,
                                  child: mic,
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    if (!keyboard)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.md,
                          vertical: Space.xs,
                        ),
                        child: _buildDiscussionHeader(
                          context,
                          hasActivity: hasActivity,
                        ),
                      ),
                    Expanded(
                      child: commentsVisible || !hasActivity
                          ? commentsPane()
                          : const SizedBox.shrink(),
                    ),
                    if (_reactionsOpen)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.sm,
                        ),
                        child: _reactionStrip(),
                      ),
                    replyBanner,
                    mentionBar,
                    Padding(
                      padding: const EdgeInsets.all(Space.sm),
                      child: RoomCommentInput(
                        focusNode: commentFocus,
                        compact: keyboard,
                        showKeyboardDismiss: keyboard,
                        fieldKey: ValueKey('preview-room-comment-${room.id}'),
                        controller: draft,
                        attachmentAction: RoomCommentTools(
                          onOpenGif: _showPreviewGifPicker,
                        ),
                        onSend: send,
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

    // Short landscape (>= 576px wide & <= 500px high): stage & chat side by side.
    if (isShortLandscape) {
      return Scaffold(
        appBar: tightKeyboard ? null : header,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: stagePane),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: Column(
                        children: [
                          if (!keyboard)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.sm,
                              ),
                              child: _buildDiscussionHeader(
                                context,
                                hasActivity: hasActivity,
                              ),
                            ),
                          Expanded(
                            child: commentsVisible || !hasActivity
                                ? commentsPane()
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              mobileDock,
            ],
          ),
        ),
      );
    }

    // Mobile portrait (< 768px): full-width Ocean-toned capsule dock + Leave in room header.
    return Scaffold(
      appBar: tightKeyboard ? null : header,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final textScale = MediaQuery.textScalerOf(context)
                          .scale(16);
                      final roomForStage =
                          bounds.maxHeight >=
                          (keyboard
                              ? textScale * 2 + 104
                              : textScale * 3 + 112);
                      final roomForGrid =
                          bounds.maxHeight >=
                          (keyboard
                              ? textScale * 4 + 255
                              : textScale * 5 +
                                    (session.speakers.length <= 8 ? 235 : 290));
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (roomForStage)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.md,
                              ),
                              child:
                                  roomForGrid &&
                                      !SadaLayout.stacksForLargeText(context)
                                  ? stageContent(
                                      compact: keyboard,
                                      allowExpansion: false,
                                    )
                                  : stageSummary,
                            ),
                          if (hasActivity && !keyboard)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.md,
                              ),
                              child: _buildDiscussionHeader(
                                context,
                                hasActivity: true,
                              ),
                            ),
                          Expanded(
                            child: commentsVisible || !hasActivity
                                ? commentsPane()
                                : const SizedBox.shrink(),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                mobileDock,
              ],
            ),
            if (!keyboard)
              if (_lastReaction case final reaction?)
                PositionedDirectional(
                  end: Space.md,
                  bottom: 72,
                  child: IgnorePointer(
                    child: RoomReactionPulse(
                      key: ValueKey(_reactionSequence),
                      reaction: reaction.$1,
                      emoji: reaction.$2,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
