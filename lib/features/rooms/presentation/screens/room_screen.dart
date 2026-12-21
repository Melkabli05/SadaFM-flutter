import 'dart:async';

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

  String _activityCode(DemoActivity? activity) => switch (activity) {
    DemoActivity.quiz => 'QUIZ_ROUND',
    DemoActivity.wordClue => 'WORD_CHALLENGE',
    DemoActivity.hotSeat => 'HOT_SEAT',
    DemoActivity.twoTruths => 'TWO_TRUTHS',
    DemoActivity.storyChain => 'FINISH_SENTENCE',
    DemoActivity.poll => 'POLL',
    null => '',
  };

  String _activityDetail(DemoActivity activity) => switch (activity) {
    DemoActivity.poll => 'Which topic should we practice next?',
    DemoActivity.quiz => 'Round 1 of 5 · Pick the best phrase',
    DemoActivity.wordClue => 'Describe the word without saying it',
    DemoActivity.hotSeat => '2 min turn · Ask anything in English',
    DemoActivity.twoTruths => 'Guess which statement is the lie',
    DemoActivity.storyChain => 'Add one sentence to continue the story',
  };

  Future<void> _openDemoActivitySheet({
    required DemoActivity activity,
    required String label,
    required bool canHost,
    required VoidCallback onEnd,
  }) {
    final code = _activityCode(activity);
    final tone = activityAccent(code).colors(context.colors);
    final options = activity == DemoActivity.poll
        ? const [
            ('Travel & culture', 6),
            ('Daily idioms', 4),
            ('Movies & books', 3),
          ]
        : const [
            ('Break the ice', 5),
            ('Hit the nail', 2),
            ('Once in a blue moon', 1),
          ];
    int? selectedIndex;
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: SadaShapes.sheet,
      sheetAnimationStyle: SadaMotion.controlSheet(context),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final totalVotes = options.fold<int>(
            selectedIndex == null ? 0 : 1,
            (sum, item) => sum + item.$2,
          );
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.md,
                0,
                Space.md,
                Space.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Space.sm,
                children: [
                  Row(
                    spacing: Space.sm,
                    children: [
                      SadaAccentIcon(
                        icon: activityIcon(code),
                        accent: activityAccent(code),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label, style: context.text.titleMedium),
                            Text(
                              context.l.activityDemo,
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    _activityDetail(activity),
                    style: context.text.bodyMedium,
                  ),
                  if (activity == DemoActivity.poll ||
                      activity == DemoActivity.quiz)
                    for (var i = 0; i < options.length; i++)
                      Material(
                        color: selectedIndex == i
                            ? tone.container
                            : context.colors.surfaceContainer,
                        shape: SadaShapes.large,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => setSheetState(() => selectedIndex = i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.md,
                              vertical: Space.compact,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: Space.xs,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        options[i].$1,
                                        style: context.text.bodyMedium
                                            ?.copyWith(
                                              color: selectedIndex == i
                                                  ? tone.onContainer
                                                  : context.colors.onSurface,
                                              fontWeight: selectedIndex == i
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                      ),
                                    ),
                                    if (activity == DemoActivity.poll)
                                      Text(
                                        '${totalVotes == 0 ? 0 : (((options[i].$2 + (selectedIndex == i ? 1 : 0)) / totalVotes) * 100).round()}%',
                                        style: context.text.labelMedium
                                            ?.copyWith(
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      )
                                    else if (selectedIndex == i)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 18,
                                        color: tone.ink,
                                      ),
                                  ],
                                ),
                                if (activity == DemoActivity.poll)
                                  LinearProgressIndicator(
                                    value: totalVotes == 0
                                        ? 0
                                        : (options[i].$2 +
                                                  (selectedIndex == i
                                                      ? 1
                                                      : 0)) /
                                              totalVotes,
                                    minHeight: 6,
                                    borderRadius: BorderRadius.circular(999),
                                    color: tone.ink,
                                    backgroundColor:
                                        context.colors.surfaceContainerHighest,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  if (canHost)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          onEnd();
                        },
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: Text(context.l.endPreview),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActivityPeek({
    required DemoActivity activity,
    required String label,
    required bool canHost,
    required VoidCallback onEnd,
  }) => Padding(
    padding: const EdgeInsets.only(top: Space.sm),
    child: RoomActivityPeek(
      code: _activityCode(activity),
      title: label,
      status: context.l.live,
      detail: _activityDetail(activity),
      onOpen: () => _openDemoActivitySheet(
        activity: activity,
        label: label,
        canHost: canHost,
        onEnd: onEnd,
      ),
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
      ],
    );
    Widget activityPeek() => _buildActivityPeek(
      activity: activity!,
      label: activityLabel,
      canHost: canHost,
      onEnd: controller.endPreview,
    );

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
                              icon: activityIcon(_activityCode(activity)),
                              onPressed: () => _openDemoActivitySheet(
                                activity: activity,
                                label: activityLabel,
                                canHost: canHost,
                                onEnd: controller.endPreview,
                              ),
                            )
                          else if (canHost)
                            SadaMenuAction(
                              label: context.l.activities,
                              icon: Icons.sports_esports_outlined,
                              onPressed: chooseActivity,
                            ),
                          if (tightKeyboard)
                            SadaMenuAction(
                              label: context.l.roomLeave,
                              icon: Icons.logout_rounded,
                              onPressed: () => _handleLeaveTap(
                                canHost: canHost,
                                onStage: session.onStage,
                                onLeaveStage: controller.leaveStage,
                              ),
                            ),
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
