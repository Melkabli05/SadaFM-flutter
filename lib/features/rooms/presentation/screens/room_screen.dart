import 'dart:async';

import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_bar.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:flutter/services.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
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
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_launcher.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/demo_activity_workspace.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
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

  Future<void> _openHostSettings() async {
    final session = ref.read(roomSessionProvider);
    final room = session.room;
    if (room == null || room.id != widget.id || !room.owned) return;
    await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      shape: SadaShapes.sheet,
      sheetAnimationStyle: SadaMotion.controlSheet(context),
      builder: (_) => RoomHostSettingsSheet(
        title: room.title,
        topic: room.topic,
        maxStageSeats: room.maxStageSeats,
        seatChoices: [
          for (final seats in const [8, 10, 12])
            if (seats >= session.speakers.length || seats == room.maxStageSeats)
              seats,
          if (!const [8, 10, 12].contains(room.maxStageSeats))
            room.maxStageSeats,
        ],
        onSave: (title, topic, seats) async => ref
            .read(roomSessionProvider.notifier)
            .savePreviewRoomSettings(room.id, title, topic, seats),
      ),
    );
  }

  Future<void> _endPreviewRoom() async {
    final confirmed = await confirmAction(
      context,
      context.l.endRoomConfirmationTitle,
      description: context.l.demo,
      action: context.l.endRoom,
      isDestructive: true,
      icon: Icons.power_settings_new,
    );
    if (!confirmed || !mounted) return;
    final room = ref.read(roomSessionProvider).room;
    if (room?.id != widget.id || room?.owned != true) return;
    await _leavePreviewRoom();
  }

  Future<void> _leavePreviewRoom() async {
    if (!await _confirmDiscardDraftIfNeeded() || !mounted) return;
    if (ref.read(roomSessionProvider).room?.id == widget.id) _exitRoom();
  }

  Future<void> _handleLeaveTap({
    required bool onStage,
    required VoidCallback onLeaveStage,
  }) async {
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
        await _leavePreviewRoom();
      }
      return;
    }

    // Listening: ask only if there is an unsent draft; otherwise leave directly.
    await _leavePreviewRoom();
  }

  Widget _buildActivityPeek(DemoActivity activity, RoomSession session) =>
      Padding(
        padding: const EdgeInsets.only(top: Space.xs),
        child: RoomActivityPeek(
          key: const ValueKey('demo-room-activity-peek'),
          code: activity.code,
          title: activity.label(context),
          status:
              session.activityChoice != null ||
                  session.activityAnswer.isNotEmpty
              ? context.l.activityAnswerSubmitted
              : null,
          detail: activity.prompt(context),
          onOpen: () => showDemoActivityWorkspace(context, widget.id, activity),
        ),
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
    final activityLabel = activity?.label(context) ?? '';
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
    final splitLayout = roomUsesSplitLayout(context);
    final tightKeyboard = !roomHeaderFitsWithKeyboard(context);
    final compactStage = SadaLayout.stacksForLargeText(context);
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
    final inviteSeconds = session.microMicInviteSeconds;
    final turnSeconds = session.microMicTurnSeconds;
    final compactMicroMic =
        keyboard ||
        MediaQuery.sizeOf(context).height < 700 ||
        SadaLayout.stacksForLargeText(context);
    final microMic = switch ((inviteSeconds, turnSeconds)) {
      (0, _) => Semantics(
        liveRegion: true,
        child: Text(
          context.l.microMicInvitationExpired,
          style: context.text.bodySmall,
          maxLines: keyboard ? 1 : 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      (final seconds?, _) => MicroMicInvitationCard(
        seconds: seconds,
        inviter: room.host,
        compact: compactMicroMic,
        onAccept: session.hasSeat
            ? () => controller.respondToPreviewMicroMic(true)
            : null,
        onPass: () => controller.respondToPreviewMicroMic(false),
      ),
      (_, final seconds?) => MicroMicTurnStatus(
        seconds: seconds,
        canExtend: true,
        compact: keyboard,
        onExtend: controller.extendPreviewMicroMic,
      ),
      _ => null,
    };
    void leave() => canHost
        ? unawaited(_leavePreviewRoom())
        : unawaited(
            _handleLeaveTap(
              onStage: session.onStage,
              onLeaveStage: controller.leaveStage,
            ),
          );
    final returnToAudience = session.onStage && !canHost
        ? controller.leaveStage
        : null;
    final hasActivity = activity != null;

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
      ],
    );
    Widget activityPeek() => _buildActivityPeek(activity!, session);

    final stagePane = LayoutBuilder(
      builder: (context, bounds) {
        final textSize = MediaQuery.textScalerOf(context).scale(16);
        final gridBudget = stageGridBudget(
          bounds.maxWidth - 2 * Space.sm,
          session.speakers.length,
          textSize,
          compactStage,
        );
        if (keyboard && bounds.maxHeight < 64) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.all(Space.sm),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!keyboard &&
                    !compactStage &&
                    bounds.maxHeight >= gridBudget)
                  stageContent(compact: false, allowExpansion: false)
                else
                  stageSummary,
                if (hasActivity && !keyboard) activityPeek(),
              ],
            ),
          ),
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
                if (_reactionsOpen) _reactionStrip(),
                replyBanner,
                mentionBar,
                ?microMic,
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
                  showStartAction: inviteSeconds == null || inviteSeconds == 0,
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
                  roomActions:
                      keyboard ||
                          MediaQuery.sizeOf(context).width < 360 ||
                          MediaQuery.sizeOf(context).height < 700
                      ? [
                          SadaMenuAction(
                            label: context.l.roomSeeAllSpeakers,
                            icon: Icons.groups_outlined,
                            onPressed: () => showPreviewRoomRoster(
                              context,
                              room,
                              session,
                              stage: true,
                            ),
                          ),
                          if (session.listeners.isNotEmpty)
                            SadaMenuAction(
                              label: context.l.viewAllListeners,
                              icon: Icons.headphones_outlined,
                              onPressed: () =>
                                  showPreviewRoomRoster(context, room, session),
                            ),
                          if (hasActivity)
                            SadaMenuAction(
                              label: activityLabel,
                              icon: activityIcon(activity.code),
                              onPressed: () => showDemoActivityWorkspace(
                                context,
                                room.id,
                                activity,
                              ),
                            ),
                          if (tightKeyboard) ...[
                            if (canHost)
                              SadaMenuAction(
                                label: context.l.roomSettings,
                                icon: Icons.tune,
                                onPressed: _openHostSettings,
                              ),
                            SadaMenuAction(
                              label: context.l.roomLeave,
                              icon: Icons.logout_rounded,
                              onPressed: leave,
                            ),
                            if (canHost)
                              SadaMenuAction(
                                label: context.l.endRoomForEveryone,
                                icon: Icons.power_settings_new,
                                destructive: true,
                                onPressed: _endPreviewRoom,
                              ),
                          ],
                        ]
                      : const [],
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
        if (canHost)
          RoomHostMenu(
            key: const ValueKey('preview-host-menu'),
            onSettings: _openHostSettings,
            onLeave: leave,
            onEnd: _endPreviewRoom,
          )
        else
          RoomHeaderButton(
            key: const ValueKey('room-leave-dock-button'),
            kind: RoomHeaderAction.leave,
            onPressed: leave,
          ),
      ],
    );

    // Tablets and short landscape share the same composer and dock.
    if (splitLayout) {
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
                              child: Text(
                                context.l.roomComments,
                                style: context.text.titleMedium,
                              ),
                            ),
                          Expanded(child: commentsPane()),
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

    // Stacked portrait: one full-width dock with Leave in the room header.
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
                      final textSize = MediaQuery.textScalerOf(context)
                          .scale(16);
                      final commentBudget = textSize * 4 + Space.xl;
                      final activityBudget = hasActivity && !keyboard
                          ? textSize * 2 + 48
                          : 0.0;
                      final showActivity =
                          hasActivity &&
                          !keyboard &&
                          bounds.maxHeight >= commentBudget + activityBudget;
                      final stageBudget =
                          bounds.maxHeight -
                          commentBudget -
                          (showActivity ? activityBudget : 0);
                      final roomForStage = stageBudget >= textSize * 3 + 42;
                      final roomForGrid =
                          !keyboard &&
                          !compactStage &&
                          stageBudget >=
                              stageGridBudget(
                                    bounds.maxWidth - Space.md * 2,
                                    session.speakers.length,
                                    textSize,
                                    compactStage,
                                  ) +
                                  (distinctRoomTopic(room.topic) == null
                                      ? 0
                                      : textSize * 2 + Space.sm);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (roomForStage)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.md,
                              ),
                              child: roomForGrid
                                  ? stageContent(
                                      compact: false,
                                      allowExpansion: false,
                                    )
                                  : stageSummary,
                            ),
                          if (showActivity)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.md,
                              ),
                              child: activityPeek(),
                            ),
                          Expanded(child: commentsPane()),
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
