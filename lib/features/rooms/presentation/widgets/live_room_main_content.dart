import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/room_poll_panel.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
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

  @override
  State<LiveRoomMainContent> createState() => _LiveRoomMainContentState();
}

class _LiveRoomMainContentState extends State<LiveRoomMainContent> {
  bool? _compactConversationStage;
  bool _preferPoll = false;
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
      final wide = roomUsesSplitLayout(context);
      final hasGame = room.activity != null;
      final hasPoll = room.poll != null;
      final hasActivity = hasGame || hasPoll;
      final showingPoll = hasPoll && (_preferPoll || !hasGame);
      final canSwitchActivity = hasGame && hasPoll;
      final textSize = MediaQuery.textScalerOf(context).scale(16);
      final reserveForComments = textSize * 4 + Space.xl;
      final stripBudget = textSize * 2 + 36;
      final allowStrip =
          !widget.keyboardOpen &&
          !activityFocus &&
          hasActivity &&
          bounds.maxHeight >= reserveForComments + stripBudget;
      final stageBudget = wide
          ? bounds.maxHeight
          : bounds.maxHeight -
                reserveForComments -
                (allowStrip ? stripBudget : 0);
      final paneWidth = wide
          ? (bounds.maxWidth - Space.lg) / 2
          : bounds.maxWidth;
      final largeText = SadaLayout.stacksForLargeText(context);
      final columns = stageColumnCount(
        paneWidth,
        room.speakers.length,
        largeText,
      );
      final previewCount = room.speakers.length.clamp(0, columns * 2);
      final rows = (previewCount / columns).ceil();
      final gridBudget =
          28.0 +
          rows * (78 + textSize * 1.4) +
          (room.speakers.length > previewCount ? 56 : 0) +
          61;
      final gridFits =
          !widget.keyboardOpen &&
          !SadaLayout.stacksForLargeText(context) &&
          stageBudget >= gridBudget;
      final canShowGrid = gridFits && !activityFocus && !commentsFocus;
      final compactStage = !canShowGrid || (_compactConversationStage ?? false);
      final presenceHeight = textSize * 3 + 42;
      final showPresence = stageBudget >= presenceHeight;
      final showStageTools =
          stageBudget >= (compactStage ? presenceHeight + 61 : gridBudget);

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
      final activity = showingPoll
          ? RoomPollPanel(
              voice: widget.voice,
              room: room,
              onOpenFocus: openActivity,
            )
          : LiveActivityPanel(
              widget.voice,
              room,
              widget.currentUserId,
              key: _activityKey,
              onOpenFocus: openActivity,
            );
      final switchLabel = showingPoll
          ? RoomActivity.values
                    .where((v) => v.code == room.activity?['type'])
                    .firstOrNull
                    ?.label(context) ??
                context.l.roomActivity
          : context.l.poll;
      Widget switchActivity() => IconButton.filledTonal(
        key: const ValueKey('room-switch-activity'),
        tooltip: switchLabel,
        onPressed: () {
          if (activityFocus) FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _preferPoll = !showingPoll);
        },
        icon: Icon(
          activityIcon(
            showingPoll ? (room.activity?['type'] as String?) : 'POLL',
          ),
        ),
        style: IconButton.styleFrom(minimumSize: const Size.square(48)),
      );
      Widget activityPreview() => Row(
        children: [
          Expanded(child: activity),
          if (canSwitchActivity) ...[
            const SizedBox(width: Space.xs),
            switchActivity(),
          ],
        ],
      );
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
              onShowAll: !compactStage || !showStageTools || widget.keyboardOpen
                  ? showSpeakers
                  : null,
            ),
          if (showStageTools)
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
                      if (compactStage && !gridFits) {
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
        return Row(
          key: ValueKey(
            commentsFocus
                ? 'live-room-expanded-comments'
                : 'live-room-expanded-content',
          ),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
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
                          children: [stage, if (allowStrip) activityPreview()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: Space.lg),
            Expanded(child: conversation),
          ],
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
                  final previewHeight = area.maxHeight >= 200
                      ? (area.maxHeight * .26).clamp(80.0, 135.0)
                      : 0.0;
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
      return Column(
        key: ValueKey(
          commentsFocus
              ? 'live-room-comments-focus'
              : 'live-room-stacked-content',
        ),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          stage,
          if (showPresence)
            Divider(
              height: 1,
              thickness: 1,
              color: context.colors.outlineVariant,
            ),
          if (allowStrip) activityPreview(),
          Expanded(child: conversation),
        ],
      );
    },
  );
}
