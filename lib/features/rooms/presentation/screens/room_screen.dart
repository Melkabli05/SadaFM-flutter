import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_standings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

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
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_scaffold.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_adaptive_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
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
import 'package:sadafm_mobile/features/engagements/models/demo_word_clue.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_input_mode.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_composer_context.dart';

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
  (String, String)? _lastReaction;
  bool _reactionsOpen = false;
  DemoActivity? _preferredActivity, _typingActivity;
  bool _activityExpanded = false;
  final _activityText = TextEditingController();
  final _activityFocus = FocusNode(debugLabel: 'Preview activity input');

  ActivityInputMode? _modeFor(DemoActivity? activity, RoomSession session) {
    if (activity == null ||
        !session.activities.contains(activity) ||
        session.responseFor(activity).answer.isNotEmpty) {
      return null;
    }
    return switch (activity) {
      DemoActivity.wordClue => ActivityInputMode.word,
      DemoActivity.storyChain => ActivityInputMode.story,
      DemoActivity.hotSeat => ActivityInputMode.hotSeat,
      _ => null,
    };
  }

  void _composeActivity(DemoActivity activity) {
    final session = ref.read(roomSessionProvider);
    if (session.room?.id != widget.id || _modeFor(activity, session) == null) {
      return;
    }
    commentFocus.unfocus();
    setState(() {
      _typingActivity = activity;
      _preferredActivity = activity;
      _activityExpanded = false;
      _reactionsOpen = false;
      _activityText.text = session.responseFor(activity).draft;
      _activityText.selection = TextSelection.collapsed(
        offset: _activityText.text.length,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _typingActivity == activity) _activityFocus.requestFocus();
    });
  }

  void _closeActivityInput({bool focusChat = false}) {
    _activityFocus.unfocus();
    if (_typingActivity != null) setState(() => _typingActivity = null);
    if (focusChat) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) commentFocus.requestFocus();
      });
    }
  }

  void _openActivity(DemoActivity activity) {
    _closeActivityInput();
    commentFocus.unfocus();
    setState(() {
      _preferredActivity = activity;
      _activityExpanded = true;
    });
  }

  void _collapseActivity() {
    setState(() => _activityExpanded = false);
  }

  void _sendGame() {
    final activity = _typingActivity;
    final session = ref.read(roomSessionProvider);
    final mode = _modeFor(activity, session);
    if (activity == null ||
        mode == null ||
        session.room?.id != widget.id ||
        _activityText.text.trim().isEmpty ||
        _activityText.text.characters.length > mode.limit) {
      return;
    }
    final controller = ref.read(roomSessionProvider.notifier);
    controller.saveActivityDraft(activity, _activityText.text);
    controller.submitActivityAnswer(activity);
    final response = ref.read(roomSessionProvider).responseFor(activity);
    if (response.answer.isNotEmpty) {
      _activityText.clear();
      _closeActivityInput();
    } else if (activity == DemoActivity.wordClue && response.draft.isEmpty) {
      _activityText.clear();
    }
  }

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
          if (ref.read(roomSessionProvider).room?.id != widget.id) return;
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
    _activityFocus.dispose();
    _activityText.dispose();
    super.dispose();
  }

  void send() {
    if (ref.read(roomSessionProvider).room?.id != widget.id) return;
    if (ref
        .read(roomSessionProvider.notifier)
        .comment(draft.text, mentions: draft.mentionsForTrimmedText)) {
      draft.clear();
      _scrollToLatest();
    }
  }

  void _replyTo(DemoRoomComment comment) {
    if (ref.read(roomSessionProvider).room?.id != widget.id) return;
    ref.read(roomSessionProvider.notifier).selectReply(comment.id);
    _closeActivityInput(focusChat: true);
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
      roomId: room.id,
      language: room.language,
      topic: room.topic,
      title: room.title,
    );
    if (mounted &&
        selected != null &&
        ref.read(roomSessionProvider).room?.id == room.id) {
      ref.read(roomSessionProvider.notifier).preview(selected);
      setState(() {
        _preferredActivity = selected;
        _activityExpanded = false;
      });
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
    if (ref.read(roomSessionProvider.notifier).commentGif(picked)) {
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
              availabilityMessage: sameRoom && !current.hasSeat
                  ? context.l.stageAtCapacity
                  : null,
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
      context.l.roomDiscardDraftPrompt,
      action: context.l.roomDiscardAndLeave,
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
    await showPreviewRoomContentSheet<bool>(
      context: context,
      roomId: room.id,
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
                  title: Text(context.l.roomLeave),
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

  Widget _buildActivityPeek(
    DemoActivity activity,
    RoomSession session, {
    required bool inlineVote,
    required double paneWidth,
  }) {
    final response = session.responseFor(activity);
    final mode = RoomStandingMode.forActivity(activity);
    final started = session.activityStarts[activity];
    final duration = RoomSession.activityDuration(activity);
    final showCountdown =
        started != null &&
        duration != null &&
        (activity == DemoActivity.poll ||
            (response.answer.isEmpty && response.choice == null));
    final inputMode = _modeFor(activity, session);
    final word = activity == DemoActivity.wordClue;
    final wordMask = DemoWordClue.mask(
      session.previewWordIndex,
      session.previewWordHints,
    );
    final wordPrompt = activity.prompt(
      context,
      wordIndex: session.previewWordIndex,
    );
    final wordInline = word && inlineVote && _typingActivity != activity;
    final quizResult =
        inlineVote && activity == DemoActivity.quiz && response.choice != null;
    final wordProgress = context.l.wordClueRound(
      session.previewWordIndex + 1,
      DemoWordClue.words.length,
    );
    final controller = ref.read(roomSessionProvider.notifier);
    final alternate = session.activities
        .where((candidate) => candidate != activity)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: RoomActivityRail(
        code: activity.code,
        peek: RoomActivityPeek(
          contained: wordInline || (inlineVote && !word),
          key: const ValueKey('demo-room-activity-peek'),
          code: activity.code,
          title: activity.label(context),
          detailLines: 2,
          countdown:
              showCountdown &&
                  !(_typingActivity == activity &&
                      (MediaQuery.viewInsetsOf(context).bottom > 0 ||
                          MediaQuery.sizeOf(context).height < 700))
              ? ActivityCountdown(
                  startedAt: started,
                  endsAt: started + duration * 1000,
                  now: () => DateTime.now().millisecondsSinceEpoch,
                )
              : null,
          onStandings:
              activity != DemoActivity.poll &&
                  session.previewStandings.forMode(mode).isNotEmpty
              ? () => showPreviewStandings(context, widget.id, mode)
              : null,
          status:
              activity == DemoActivity.storyChain &&
                  session.previewStoryCompleted
              ? context.l.activityResultsReady
              : word && session.previewWordSolved
              ? context.l.activityWordSolved
              : word && session.previewWordMiss && _typingActivity != activity
              ? context.l.activityWordTryAgain
              : word
              ? wordProgress
              : activity.correctChoice != null && response.choice != null
              ? (response.choice == activity.correctChoice
                    ? context.l.correctAnswer
                    : context.l.incorrectAnswer)
              : !inlineVote &&
                    (response.choice != null || response.answer.isNotEmpty)
              ? context.l.activityAnswerSubmitted
              : null,
          detail: activity.correctChoice != null && response.choice != null
              ? activity.options(context)[activity.correctChoice!]
              : word && response.answer.isNotEmpty
              ? response.answer
              : word
              ? (wordInline || _typingActivity == activity
                    ? wordPrompt
                    : '$wordMask · $wordPrompt')
              : activity == DemoActivity.storyChain &&
                    response.answer.isNotEmpty
              ? response.answer
              : activity.prompt(context),
          onOpen: () => _openActivity(activity),
          onPrimaryAction: inputMode != null && _typingActivity != activity
              ? () => _composeActivity(activity)
              : null,
          primaryActionLabel:
              inputMode == null || _typingActivity == activity || word
              ? null
              : inputMode.hint(context),
        ),
        alternate: alternate == null
            ? null
            : RoomActivitySwitch(
                key: const ValueKey('preview-room-switch-activity'),
                code: alternate.code,
                label: alternate.label(context),
                showLabel: paneWidth >= 480,
                onPressed: () {
                  _closeActivityInput();
                  setState(() => _preferredActivity = alternate);
                },
              ),
        inlineContent: wordInline
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (response.answer.isEmpty)
                    WordClueBoard(
                      mask: wordMask,
                      language: 'en',
                      compact: true,
                      embedded: true,
                      onGuess: inputMode != null
                          ? () => _composeActivity(activity)
                          : null,
                    ),
                  if (session.room?.owned == true)
                    WordClueHostActions(
                      showHint:
                          response.answer.isEmpty &&
                          session.previewWordHints <
                              DemoWordClue
                                      .words[session.previewWordIndex]
                                      .length -
                                  1,
                      showReveal: response.answer.isEmpty,
                      showNext:
                          response.answer.isNotEmpty &&
                          session.previewWordIndex <
                              DemoWordClue.words.length - 1,
                      onHint: controller.previewWordHint,
                      onReveal: controller.revealPreviewWord,
                      onNext: controller.nextPreviewWord,
                    ),
                ],
              )
            : quizResult
            ? Text(
                context.l.demoQuizExplanation,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyMedium?.copyWith(
                  color: activityAccent(activity.code)
                      .colors(context.colors)
                      .onContainer,
                ),
              )
            : inlineVote && !word
            ? InlineRoomChoices(
                key: ValueKey(
                  activity == DemoActivity.poll
                      ? 'preview-inline-poll'
                      : 'preview-inline-game',
                ),
                poll: activity == DemoActivity.poll,
                options: activity.options(context),
                selectedIndex: response.choice,
                counts: activity == DemoActivity.poll
                    ? [
                        6 + (response.choice == 0 ? 1 : 0),
                        4 + (response.choice == 1 ? 1 : 0),
                      ]
                    : const [],
                onVote: (index) => ref
                    .read(roomSessionProvider.notifier)
                    .chooseActivityAnswer(activity, index),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final session = ref.watch(roomSessionProvider);
    // Reset only presentation after the last activity ends; never reopen a
    // later activity just because the previous workspace was expanded.
    if (!session.activities.contains(_preferredActivity)) {
      _preferredActivity = session.activity;
    }
    if (session.activities.isEmpty) _activityExpanded = false;
    if (_typingActivity != null && _modeFor(_typingActivity, session) == null) {
      _typingActivity = null;
    }
    final input = _modeFor(_typingActivity, session);
    final expanded = _activityExpanded && session.activities.isNotEmpty;
    return PopScope<Object?>(
      canPop: !keyboard && !_reactionsOpen && input == null && !expanded,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (keyboard) {
          dismissRoomKeyboard();
        } else if (_reactionsOpen) {
          _closeReactions();
        } else if (input != null) {
          _closeActivityInput();
        } else if (expanded) {
          _collapseActivity();
        }
      },
      child: RoomKeyboardOutsideTap(
        enabled: keyboard,
        editorFocus: input != null ? _activityFocus : commentFocus,
        child: _buildRoom(context, keyboard: keyboard),
      ),
    );
  }

  Widget _buildRoom(BuildContext context, {required bool keyboard}) {
    final session = ref.watch(roomSessionProvider);
    final room = session.room;
    final activity = session.activities.contains(_preferredActivity)
        ? _preferredActivity
        : session.activity;
    final activityLabel = activity?.label(context) ?? '';
    final inputMode = _modeFor(_typingActivity, session);
    final gameInputActive = inputMode != null;
    final expandedActivity = _activityExpanded && activity != null;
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
    final tightKeyboard = !roomHeaderFitsWithKeyboard(context);
    final compactStage = SadaLayout.stacksForLargeText(context);
    final canHost = room.owned;
    final canStartActivity = session.startableActivities.isNotEmpty;
    final inviteSeconds = session.microMicInviteSeconds;
    final regularInvite =
        session.invited && !session.onStage && !session.hasMicroMicInvitation;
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
        availabilityMessage: session.hasSeat ? null : context.l.stageAtCapacity,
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
      if (!session.previewStandings.isEmpty)
        SadaMenuAction(
          label: context.l.roomStandings,
          icon: Icons.leaderboard_outlined,
          onPressed: () => showPreviewStandings(
            context,
            widget.id,
            RoomStandingMode.overall,
          ),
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
    final compactTools =
        keyboard ||
        MediaQuery.sizeOf(context).width < SadaBreakpoints.extraCompact ||
        MediaQuery.sizeOf(context).height < 700 ||
        compactStage;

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
    final reply = byId[session.replyToId];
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
            onClear: () => controller.selectReply(null),
          );
    final commentIndices = {
      for (var index = 0; index < visibleComments.length; index++)
        ValueKey('preview-room-comment-item-${visibleComments[index].id}'):
            index,
    };
    final commentsPane = ListView.builder(
      key: const ValueKey('preview-room-comments-scroll'),
      controller: commentsScroll,
      scrollCacheExtent: _commentJump.scrollCacheExtent,
      keyboardDismissBehavior: roomCommentKeyboardDismissBehavior(context),
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      itemCount: visibleComments.isEmpty ? 1 : visibleComments.length,
      findChildIndexCallback: (key) => commentIndices[key],
      itemBuilder: (_, index) {
        if (visibleComments.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Text(context.l.noComments, style: context.text.bodySmall),
          );
        }
        final comment = visibleComments[index];
        return DemoRoomCommentTile(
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
        );
      },
    );

    final inviter = room.stageInviter;
    final dock = StageInvitationPrompt(
      key: ValueKey(room.id),
      active: regularInvite,
      deadline: session.stageInviteExpiry,
      inviter: inviter == null
          ? null
          : (name: inviter, avatar: demoAvatarFor(inviter)),
      editorFocus: gameInputActive ? _activityFocus : commentFocus,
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
        return RoomDockSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.xs,
            children: [
              if (_reactionsOpen) _reactionStrip(),
              if (!gameInputActive) ...[replyBanner, mentionBar],
              if (gameInputActive)
                ActivityComposerContext(
                  mode: inputMode,
                  countdown:
                      session.activityStarts[_typingActivity] != null &&
                          RoomSession.activityDuration(_typingActivity!) != null
                      ? ActivityCountdown(
                          startedAt: session.activityStarts[_typingActivity],
                          endsAt:
                              session.activityStarts[_typingActivity]! +
                              RoomSession.activityDuration(_typingActivity!)! *
                                  1000,
                          now: () => DateTime.now().millisecondsSinceEpoch,
                        )
                      : null,
                  prompt: _typingActivity!.prompt(
                    context,
                    wordIndex: session.previewWordIndex,
                  ),
                  wordMask: inputMode == ActivityInputMode.word
                      ? DemoWordClue.mask(
                          session.previewWordIndex,
                          session.previewWordHints,
                        )
                      : null,
                  wordMiss:
                      inputMode == ActivityInputMode.word &&
                      session.previewWordMiss,
                  onClose: () => _closeActivityInput(focusChat: keyboard),
                ),

              ?microMic,
              LiveRoomDock(
                focusNode: gameInputActive ? _activityFocus : commentFocus,
                fieldKey: gameInputActive
                    ? ValueKey('demo-activity-draft-${_typingActivity!.name}')
                    : ValueKey('preview-room-comment-${room.id}'),
                controller: gameInputActive ? _activityText : draft,
                onSend: gameInputActive ? _sendGame : send,
                inputHint: inputMode?.hint(context),
                inputLimit: inputMode?.limit ?? roomCommentLimit,
                sendLabel: inputMode?.sendLabel(context),
                onChanged: gameInputActive
                    ? (value) =>
                          controller.saveActivityDraft(_typingActivity!, value)
                    : null,
                onStage: session.onStage,
                muted: session.muted,
                handRaised: session.handRaised,
                onToggleMic: controller.toggleMic,
                onToggleHand: controller.raiseHand,
                onReturnToAudience: returnToAudience,
                showStartAction: !session.hasMicroMicInvitation,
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
                onOpenGames: hasActivity
                    ? (expandedActivity
                          ? _collapseActivity
                          : () => _openActivity(activity))
                    : canStartActivity
                    ? chooseActivity
                    : null,
                activityLabel: hasActivity
                    ? (expandedActivity
                          ? context.l.roomFocusConversation
                          : activityLabel)
                    : null,
                activityIcon: hasActivity
                    ? (expandedActivity
                          ? Icons.close_fullscreen
                          : activityIcon(activity.code))
                    : null,
                onOpenReactions: gameInputActive ? null : _toggleReactions,
                reactionsOpen: _reactionsOpen,
                onOpenGif: gameInputActive ? null : _showPreviewGifPicker,
                roomActions: [
                  if (hasActivity && canStartActivity)
                    SadaMenuAction(
                      label: context.l.startActivity,
                      icon: Icons.sports_esports_outlined,
                      onPressed: chooseActivity,
                    ),
                  if (compactTools) ...[
                    if (keyboard && regularInvite)
                      SadaMenuAction(
                        label: context.l.decline,
                        icon: Icons.close,
                        onPressed: controller.declineInvite,
                      ),
                    SadaMenuAction(
                      label: context.l.roomSeeAllSpeakers,
                      icon: Icons.groups_outlined,
                      onPressed: () =>
                          showPreviewRoomRoster(context, room.id, stage: true),
                    ),
                    if (session.listeners.isNotEmpty)
                      SadaMenuAction(
                        label: context.l.viewAllListeners,
                        icon: Icons.headphones_outlined,
                        onPressed: () =>
                            showPreviewRoomRoster(context, room.id),
                      ),
                    if (tightKeyboard) ...[
                      SadaMenuAction(
                        label: context.l.roomMinimize,
                        icon: Icons.keyboard_arrow_down_rounded,
                        onPressed: minimize,
                      ),
                      ...headerActions,
                    ],
                  ],
                ],
              ),
            ],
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
    final content = RoomContentFrame(
      builder: (context, height, metrics) {
        final splitLayout = metrics.split;
        final textSize = MediaQuery.textScalerOf(context).scale(16);
        final fit = fitRoomStage(
          paneWidth: metrics.paneWidth,
          paneHeight: height,
          speakers: session.speakers.length,
          textSize: textSize,
          largeText: compactStage,
          keyboardOpen: keyboard,
          split: splitLayout,
          hasActivityPeek: hasActivity && !expandedActivity,
          gameMode: hasActivity,
          inlineActivityHeight:
              activity == DemoActivity.wordClue && !gameInputActive
              ? 150
              : activity == DemoActivity.quiz &&
                    session.responseFor(activity!).choice != null
              ? 80
              : (activity == DemoActivity.poll ||
                        activity == DemoActivity.quiz ||
                        activity == DemoActivity.twoTruths) &&
                    (activity == DemoActivity.poll ||
                        session.responseFor(activity!).choice == null) &&
                    InlineRoomChoices.fits(
                      context,
                      metrics.paneWidth,
                      activity!.options(context),
                    )
              ? InlineRoomChoices.heightFor(activity.options(context))
              : 0,
          gridExtra: topic == null ? 0 : textSize * 2 + Space.sm,
        );
        final stage = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fit.summary)
              if (hasActivity && fit.grid)
                ParticipantStage(room: room, session: session, gameMode: true)
              else if (fit.grid &&
                  (!expandedActivity ||
                      splitLayout ||
                      height >=
                          stageGridBudget(
                                metrics.paneWidth,
                                session.speakers.length,
                                textSize,
                                compactStage,
                              ) +
                              330))
                stageContent()
              else
                stageSummary,
            if (fit.activityPeek)
              _buildActivityPeek(
                activity!,
                session,
                inlineVote: fit.activityInline,
                paneWidth: metrics.paneWidth,
              ),
          ],
        );
        if (expandedActivity) {
          final game = DemoActivityWorkspace(
            key: ValueKey(('embedded-room-game', room.id)),
            roomId: room.id,
            activity: activity,
            embedded: true,
            onCollapse: _collapseActivity,
            onCompose: _composeActivity,
            composing: gameInputActive,
            onSelectionChanged: (value) {
              if (_typingActivity != value) _closeActivityInput();
              setState(() => _preferredActivity = value);
            },
          );
          if (splitLayout) {
            return RoomAdaptiveLayout(
              split: true,
              stage: Column(
                children: [
                  stage,
                  Expanded(child: game),
                ],
              ),
              conversation: commentsPane,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              stage,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, area) {
                    final reserve = roomActivityCommentsReserve(
                      area.maxHeight,
                      MediaQuery.textScalerOf(context).scale(14),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: area.maxHeight - reserve,
                          ),
                          child: game,
                        ),
                        if (reserve > 0) Expanded(child: commentsPane),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        }
        return RoomAdaptiveLayout(
          split: splitLayout,
          stage: splitLayout ? SingleChildScrollView(child: stage) : stage,
          conversation: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (splitLayout && !keyboard)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l.roomComments,
                      style: context.text.roomSectionTitle,
                    ),
                  ),
                ),
              Expanded(child: commentsPane),
            ],
          ),
        );
      },
    );
    return RoomScaffold(
      appBar: tightKeyboard && !roomHeaderFitsCompactCue(context)
          ? null
          : header,
      body: content,
      dock: mobileDock,
      overlays: [
        if (!keyboard)
          if (_lastReaction case final reaction?)
            PositionedDirectional(
              end: Space.md,
              bottom: Space.sm,
              child: IgnorePointer(
                child: RoomReactionPulse(
                  key: ValueKey(_reactionSequence),
                  reaction: reaction.$1,
                  emoji: reaction.$2,
                ),
              ),
            ),
      ],
    );
  }
}
