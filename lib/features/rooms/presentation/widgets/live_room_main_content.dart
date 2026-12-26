import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/room_poll_panel.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_adaptive_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';

enum LiveRoomFocus { conversation, activity, comments }

class LiveRoomMainContent extends StatefulWidget {
  const LiveRoomMainContent({
    required this.voice,
    required this.room,
    required this.currentUserId,
    required this.nativeLanguage,
    required this.imageOrigin,
    required this.focus,
    required this.onFocusChanged,
    required this.onReplySelected,
    required this.keyboardOpen,
    required this.splitLayout,
    this.onComposeActivity,
    this.composingActivity = false,
    this.onCloseActivityComposer,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final String nativeLanguage;
  final Uri imageOrigin;
  final LiveRoomFocus focus;
  final ValueChanged<LiveRoomFocus> onFocusChanged;
  final ValueChanged<RoomMessage> onReplySelected;
  final bool keyboardOpen;
  final bool splitLayout;
  final VoidCallback? onComposeActivity;
  final bool composingActivity;
  final VoidCallback? onCloseActivityComposer;

  @override
  State<LiveRoomMainContent> createState() => _LiveRoomMainContentState();
}

class _LiveRoomMainContentState extends State<LiveRoomMainContent> {
  bool? _compactConversationStage;
  bool _preferPoll = false;
  (Object?, Object?)? _activityPair;
  final _stageKey = GlobalKey();
  final _activityKey = GlobalKey();
  final _conversationKey = GlobalKey();
  final _commentsKey = GlobalKey();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final room = widget.room;
      final focus = widget.focus;
      final activityFocus = focus == LiveRoomFocus.activity;
      final commentsFocus = focus == LiveRoomFocus.comments;
      final wide = widget.splitLayout;
      final hasGame = room.activity != null;
      final hasPoll = room.poll != null;
      final hasActivity = hasGame || hasPoll;
      final pair = (room.activity?['id'], room.poll?['id']);
      if (_activityPair != pair) {
        final previous = _activityPair;
        _activityPair = pair;
        // A newly started parallel activity must not change the view a user
        // is already reading. Choose an initial view only when needed.
        final keepsSelection =
            previous != null &&
            (_preferPoll
                ? previous.$2 != null && previous.$2 == pair.$2
                : previous.$1 != null && previous.$1 == pair.$1);
        if (!keepsSelection) {
          _preferPoll =
              hasPoll &&
              (!hasGame ||
                  (room.activityTurnUserId != widget.currentUserId &&
                      room.snapshot['engagement']?['myGuess'] != null &&
                      room.snapshot['engagement']?['myPollVote'] == null &&
                      room.poll?['status'] == 'OPEN'));
        }
      }
      final showingPoll = hasPoll && (_preferPoll || !hasGame);
      final paneWidth = wide
          ? (bounds.maxWidth - roomPaneGap) / 2
          : bounds.maxWidth;
      final poll = room.poll;
      final options = [
        if (poll?['optionA'] is String) poll!['optionA'] as String,
        if (poll?['optionB'] is String) poll!['optionB'] as String,
      ];
      final inlinePoll =
          showingPoll &&
          !activityFocus &&
          ((poll?['status'] == 'OPEN' && poll?['anonymous'] != false) ||
              (poll?['status'] == 'CLOSED' &&
                  poll?['resultsHidden'] != true)) &&
          InlineRoomChoices.fits(context, paneWidth, options);
      final game = room.activity;
      final rawGameOptions = game?['options'] ?? game?['statements'];
      final gameOptions =
          rawGameOptions is List && rawGameOptions.every((v) => v is String)
          ? rawGameOptions.cast<String>()
          : <String>[];
      final inlineGame =
          !showingPoll &&
          !activityFocus &&
          (game?['type'] == 'QUIZ_ROUND' || game?['type'] == 'TWO_TRUTHS') &&
          game?['answerIndex'] == null &&
          game?['oddIndex'] == null &&
          game?['flagAssetId'] == null &&
          !(game?['type'] == 'TWO_TRUTHS' &&
              game?['authorId'] == widget.currentUserId) &&
          InlineRoomChoices.fits(context, paneWidth, gameOptions);
      final inlineWord =
          !showingPoll &&
          !activityFocus &&
          game?['type'] == 'WORD_CHALLENGE' &&
          !widget.composingActivity;
      final turn = room.activityTurnUserId == widget.currentUserId;
      final inlineQuick =
          !showingPoll &&
          !activityFocus &&
          !widget.composingActivity &&
          ((game?['type'] == 'HOT_SEAT' && (room.canManage || turn)) ||
              (game?['type'] == 'FINISH_SENTENCE' &&
                  game?['status'] != 'COMPLETED' &&
                  game?['storyLineSubmitted'] == true &&
                  (room.canManage || turn)) ||
              (game?['type'] == 'TWO_TRUTHS' &&
                  game?['oddIndex'] == null &&
                  (room.canManage ||
                      game?['authorId'] == widget.currentUserId)));
      final explanation = game?['type'] == 'TWO_TRUTHS'
          ? (game?['oddExplanation'])
          : (game?['explanation']);
      final inlineResult =
          !showingPoll &&
          !activityFocus &&
          (game?['answerIndex'] is int || game?['oddIndex'] is int) &&
          explanation is String &&
          explanation.trim().isNotEmpty;
      final canSwitchActivity = hasGame && hasPoll;
      final fit = fitRoomStage(
        paneWidth: paneWidth,
        paneHeight: bounds.maxHeight,
        speakers: room.speakers.length,
        textSize: MediaQuery.textScalerOf(context).scale(16),
        largeText: SadaLayout.stacksForLargeText(context),
        keyboardOpen: widget.keyboardOpen,
        split: wide,
        hasActivityPeek:
            hasActivity && !activityFocus && (!commentsFocus || wide),
        gameMode: hasActivity && !commentsFocus,
        inlineActivityHeight: inlinePoll
            ? InlineRoomChoices.reservedHeight
            : inlineGame
            ? InlineRoomChoices.heightFor(gameOptions) + (inlineQuick ? 56 : 0)
            : inlineWord
            ? 150
            : inlineQuick || inlineResult
            ? 80
            : 0,
      );
      final gameStage = hasActivity && !commentsFocus && fit.grid;
      final canShowGrid =
          fit.grid &&
          !commentsFocus &&
          (!activityFocus ||
              wide ||
              bounds.maxHeight >=
                  stageGridBudget(
                        paneWidth,
                        room.speakers.length,
                        MediaQuery.textScalerOf(context).scale(16),
                        SadaLayout.stacksForLargeText(context),
                      ) +
                      330);
      final compactStage = !canShowGrid || (_compactConversationStage ?? false);
      final showPresence = fit.summary;
      final showStageTools = compactStage ? fit.summaryWithAudience : fit.grid;

      void showSpeakers() => showRoomStageRoster(
        context: context,
        voice: widget.voice,
        room: room,
        currentUserId: widget.currentUserId,
        imageOrigin: widget.imageOrigin,
      );

      final openActivity = activityFocus
          ? null
          : () => widget.onFocusChanged(LiveRoomFocus.activity);
      final switchLabel = showingPoll
          ? RoomActivity.values
                    .where((v) => v.code == room.activity?['type'])
                    .firstOrNull
                    ?.label(context) ??
                context.l.roomActivity
          : context.l.poll;
      Widget switchActivity() => RoomActivitySwitch(
        key: const ValueKey('room-switch-activity'),
        label: switchLabel,
        code: showingPoll ? (room.activity?['type'] as String?) : 'POLL',
        showLabel: paneWidth >= 480,
        onPressed: () {
          if (activityFocus) FocusManager.instance.primaryFocus?.unfocus();
          if (!showingPoll && widget.composingActivity) {
            widget.onCloseActivityComposer?.call();
          }
          setState(() => _preferPoll = !showingPoll);
        },
      );
      final activity = showingPoll
          ? RoomPollPanel(
              voice: widget.voice,
              room: room,
              onOpenFocus: openActivity,
              inlineVote: fit.activityInline,
              alternate: canSwitchActivity && !activityFocus
                  ? switchActivity()
                  : null,
            )
          : LiveActivityPanel(
              widget.voice,
              room,
              widget.currentUserId,
              key: _activityKey,
              onOpenFocus: openActivity,
              onComposeActivity: widget.onComposeActivity,
              composingActivity: widget.composingActivity,
              inlineAnswer: fit.activityInline && inlineGame,
              inlineWord: fit.activityInline && inlineWord,
              inlineQuick: fit.activityInline && inlineQuick,
              inlineResult: fit.activityInline && inlineResult,
              alternate: canSwitchActivity && !activityFocus
                  ? switchActivity()
                  : null,
            );
      Widget activityPreview() => activity;
      final stage = Column(
        key: const ValueKey('room-fixed-stage'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showPresence)
            StageSpeakers(
              key: _stageKey,
              voice: widget.voice,
              room: room,
              currentUserId: widget.currentUserId,
              imageOrigin: widget.imageOrigin,
              compact: compactStage,
              summaryOnly: compactStage,
              gameMode: gameStage,
              onShowAll:
                  gameStage ||
                      !compactStage ||
                      !showStageTools ||
                      widget.keyboardOpen
                  ? showSpeakers
                  : null,
            ),
          if (showStageTools && !gameStage)
            Row(
              children: [
                Expanded(
                  child: StagePeople(
                    voice: widget.voice,
                    room: room,
                    currentUserId: widget.currentUserId,
                    imageOrigin: widget.imageOrigin,
                  ),
                ),
                if (!widget.keyboardOpen)
                  IconButton(
                    key: ValueKey(
                      compactStage
                          ? 'room-show-full-stage'
                          : 'room-show-compact-stage',
                    ),
                    tooltip: compactStage
                        ? context.l.roomShowFullStage
                        : context.l.roomCompactStage,
                    constraints: const BoxConstraints.tightFor(
                      width: Space.xxxxl,
                      height: Space.xxxxl,
                    ),
                    onPressed: () {
                      if (compactStage && !fit.grid) {
                        showSpeakers();
                      } else {
                        if (focus != LiveRoomFocus.conversation) {
                          widget.onFocusChanged(LiveRoomFocus.conversation);
                        }
                        setState(
                          () => _compactConversationStage = !compactStage,
                        );
                      }
                    },
                    icon: Icon(
                      compactStage ? Icons.unfold_more : Icons.unfold_less,
                    ),
                  ),
              ],
            ),
        ],
      );
      final fullComments = wide || !activityFocus;
      final conversation = LiveConversation(
        key: _conversationKey,
        commentsKey: _commentsKey,
        voice: widget.voice,
        room: room,
        myId: widget.currentUserId,
        imageOrigin: widget.imageOrigin,
        maxVisibleComments: fullComments ? null : 1,
        expandedComments: fullComments,
        showPoll: false,
        showContext: !widget.keyboardOpen && !activityFocus,
        commentsFocused: focus == LiveRoomFocus.comments,
        onToggleCommentsFocus: widget.keyboardOpen
            ? null
            : () => widget.onFocusChanged(
                focus == LiveRoomFocus.comments
                    ? LiveRoomFocus.conversation
                    : LiveRoomFocus.comments,
              ),
        nativeLanguage: widget.nativeLanguage,
        onReplySelected: room.chatMuted ? null : widget.onReplySelected,
        onOpenFullFeed: () => widget.onFocusChanged(LiveRoomFocus.conversation),
      );

      Widget activityHeader() => Row(
        children: [
          Expanded(
            child: TextButton.icon(
              key: const ValueKey('room-return-to-conversation'),
              onPressed: () =>
                  widget.onFocusChanged(LiveRoomFocus.conversation),
              style: TextButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
              ),
              icon: const Icon(Icons.close_fullscreen),
              label: Text(context.l.roomFocusConversation),
            ),
          ),
          if (canSwitchActivity) switchActivity(),
        ],
      );

      Widget activityPane({bool fitContent = false}) => LayoutBuilder(
        builder: (context, pane) {
          // A short IME/landscape window must still be scrollable, even if
          // there is not enough height for the fixed header.
          if (pane.maxHeight < 96) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [activityHeader(), activity],
              ),
            );
          }
          return Column(
            mainAxisSize: fitContent ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              activityHeader(),
              Flexible(
                fit: fitContent ? FlexFit.loose : FlexFit.tight,
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.manual,
                  child: activity,
                ),
              ),
            ],
          );
        },
      );
      if (wide) {
        return RoomAdaptiveLayout(
          key: ValueKey(
            commentsFocus
                ? 'live-room-expanded-comments'
                : 'live-room-expanded-content',
          ),
          split: true,
          stage: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (activityFocus) ...[
                if (showPresence)
                  Flexible(child: SingleChildScrollView(child: stage)),
                Expanded(flex: 2, child: activityPane()),
              ] else
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        stage,
                        if (fit.activityPeek) activityPreview(),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          conversation: conversation,
        );
      }
      if (activityFocus) {
        return Column(
          key: const ValueKey('live-room-activity-focus'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            stage,
            Expanded(
              child: LayoutBuilder(
                builder: (context, area) {
                  final previewHeight = roomActivityCommentsReserve(
                    area.maxHeight,
                    MediaQuery.textScalerOf(context).scale(14),
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: area.maxHeight - previewHeight,
                        ),
                        child: activityPane(fitContent: true),
                      ),
                      if (previewHeight > 0)
                        Expanded(
                          child: SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.manual,
                            child: conversation,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      }
      return RoomAdaptiveLayout(
        key: ValueKey(
          commentsFocus
              ? 'live-room-comments-focus'
              : 'live-room-stacked-content',
        ),
        split: false,
        stage: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            stage,
            if (showPresence)
              Divider(
                height: 1,
                thickness: 1,
                color: context.colors.outlineVariant,
              ),
            if (fit.activityPeek) activityPreview(),
          ],
        ),
        conversation: conversation,
      );
    },
  );
}
