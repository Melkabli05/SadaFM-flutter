import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoModalPopupRoute;

import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audio_routes_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_invitation_prompt.dart';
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
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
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

  Future<void> _openPreviewMicroMicDetails() async {
    final id = ref.read(roomSessionProvider).room?.id;
    if (id == null || id != widget.id) return;
    ModalRoute<bool>? sheet;
    final subscription = ref.listenManual(roomSessionProvider, (_, next) {
      final route = sheet;
      if (next.room?.id == id || route == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    });
    try {
      Widget buildDetails(BuildContext context) {
        sheet = ModalRoute.of<bool>(context);
        return Consumer(
          builder: (context, ref, _) {
            final current = ref.watch(roomSessionProvider);
            final sameRoom = current.room?.id == id && !current.onStage;
            return microMicInviteDetails(
              context,
              seconds: sameRoom ? current.microMicInviteSeconds : null,
              inviter: current.room?.host,
              canAccept: sameRoom && current.hasSeat,
              canPass: sameRoom,
            );
          },
        );
      }

      final answer = usesCupertinoRoomControls(context)
          ? await Navigator.of(context, rootNavigator: true).push(
              CupertinoModalPopupRoute<bool>(
                barrierLabel: context.l.close,
                semanticsDismissible: true,
                builder: buildDetails,
              ),
            )
          : await showModalBottomSheet<bool>(
              context: context,
              useSafeArea: true,
              isScrollControlled: true,
              showDragHandle: true,
              shape: SadaShapes.sheet,
              sheetAnimationStyle: SadaMotion.controlSheet(context),
              builder: buildDetails,
            );
      if (!mounted || answer == null) return;
      final current = ref.read(roomSessionProvider);
      if (current.room?.id != id ||
          current.onStage ||
          (current.microMicInviteSeconds ?? 0) <= 0 ||
          (answer && !current.hasSeat)) {
        return;
      }
      ref.read(roomSessionProvider.notifier).respondToPreviewMicroMic(answer);
    } finally {
      subscription.close();
    }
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
        if (keyboard) {
          dismissRoomKeyboard();
        } else if (_reactionsOpen) {
          _closeReactions();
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
    final inviteSeconds = session.microMicInviteSeconds;
    final regularInvite =
        session.invited &&
        !session.onStage &&
        (inviteSeconds == null || inviteSeconds == 0);
    final stageBanner =
        room.canManage &&
            !session.onStage &&
            !session.invited &&
            !session.hasSeat
        ? Text(context.l.stageAtCapacity, style: context.text.labelMedium)
        : null;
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
        onDetails: _openPreviewMicroMicDetails,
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
    void minimize() => context.canPop() ? context.pop() : context.go('/rooms');
    final headerActions = [
      SadaMenuAction(
        label: context.l.roomAudioOutput,
        icon: Icons.speaker_group_outlined,
        onPressed: () => showPreviewRoomAudioRoutes(context),
      ),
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
    ];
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
    final topic = distinctRoomTopic(room.topic, title: room.title);
    Widget stageContent() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (topic != null) RoomTopicCue(topic),
        ParticipantStage(room: room, session: session, allowExpansion: false),
      ],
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
    final commentsPane = ListView(
      key: const ValueKey('preview-room-comments-scroll'),
      controller: commentsScroll,
      scrollCacheExtent: _commentJump.scrollCacheExtent,
      keyboardDismissBehavior: roomCommentKeyboardDismissBehavior(context),
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      children: commentsList,
    );

    final inviter = room.stageInviter;
    final dock = StageInvitationPrompt(
      key: ValueKey(room.id),
      active: regularInvite,
      deadline: session.stageInviteExpiry,
      inviter: inviter == null
          ? null
          : (name: inviter, avatar: demoAvatarFor(inviter)),
      editorFocus: commentFocus,
      offerAutomatically: !keyboard,
      hasSeat: session.hasSeat,
      onJoin: controller.joinStage,
      onDecline: controller.declineInvite,
      builder: (showInvitation) {
        final stageAction = switch ((
          session.onStage,
          regularInvite,
          room.canManage,
          session.hasSeat,
        )) {
          (false, true, _, final hasSeat) => (
            label: hasSeat ? context.l.acceptInvite : context.l.stageAtCapacity,
            icon: roomJoinStageIcon,
            press: showInvitation,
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
        return Material(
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
                      showStartAction:
                          (inviteSeconds == null || inviteSeconds == 0),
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
                              if (keyboard && regularInvite)
                                SadaMenuAction(
                                  label: context.l.decline,
                                  icon: Icons.close,
                                  onPressed: controller.declineInvite,
                                ),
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
                                  onPressed: () => showPreviewRoomRoster(
                                    context,
                                    room,
                                    session,
                                  ),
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
                                SadaMenuAction(
                                  label: context.l.roomMinimize,
                                  icon: Icons.keyboard_arrow_down_rounded,
                                  onPressed: minimize,
                                ),
                                ...headerActions,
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
      },
    );
    final mobileDock = TapRegion(groupId: _reactionTrayGroup, child: dock);

    final header = roomHeaderBar(
      context,
      compact: tightKeyboard,
      title: RoomHeaderTitle(
        title: room.title,
        language: room.language,
        count: room.count,
        compact: tightKeyboard,
      ),
      onMinimize: tightKeyboard ? null : minimize,
      actions: [
        if (!tightKeyboard)
          RoomHeaderMenu(
            key: ValueKey(canHost ? 'preview-host-menu' : 'preview-guest-menu'),
            actions: headerActions,
          ),
      ],
    );

    // Change the axis, not the widget tree. The feed and dock stay mounted.
    final content = LayoutBuilder(
      builder: (context, bounds) {
        final inset = splitLayout ? Space.sm : Space.md;
        final paneWidth = splitLayout
            ? (bounds.maxWidth - 1) / 2
            : bounds.maxWidth;
        final textSize = MediaQuery.textScalerOf(context).scale(16);
        final fit = fitRoomStage(
          paneWidth: paneWidth - inset * 2,
          paneHeight: splitLayout
              ? bounds.maxHeight - Space.sm * 2
              : bounds.maxHeight,
          speakers: session.speakers.length,
          textSize: textSize,
          largeText: compactStage,
          keyboardOpen: keyboard,
          split: splitLayout,
          hasActivityPeek: hasActivity,
          gridExtra: topic == null ? 0 : textSize * 2 + Space.sm,
        );
        final stage = Padding(
          padding: EdgeInsets.symmetric(
            horizontal: inset,
            vertical: splitLayout ? Space.sm : 0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (fit.summary)
                if (fit.grid) stageContent() else stageSummary,
              if (fit.activityPeek) _buildActivityPeek(activity!, session),
            ],
          ),
        );
        return Flex(
          direction: splitLayout ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (splitLayout)
              Expanded(child: SingleChildScrollView(child: stage))
            else
              stage,
            if (splitLayout)
              const VerticalDivider(width: 1)
            else
              const SizedBox.shrink(),
            Expanded(
              child: Column(
                children: [
                  if (splitLayout && !keyboard)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                      child: Text(
                        context.l.roomComments,
                        style: context.text.titleMedium,
                      ),
                    ),
                  Expanded(child: commentsPane),
                ],
              ),
            ),
          ],
        );
      },
    );
    return Scaffold(
      appBar: tightKeyboard && !roomHeaderFitsCompactCue(context)
          ? null
          : header,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: content),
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
