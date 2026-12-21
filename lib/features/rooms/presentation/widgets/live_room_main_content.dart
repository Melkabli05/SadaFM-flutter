import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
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
    required this.commentTyping,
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
  final bool commentTyping;

  @override
  State<LiveRoomMainContent> createState() => _LiveRoomMainContentState();
}

class _LiveRoomMainContentState extends State<LiveRoomMainContent> {
  bool? _compactConversationStage;
  final _stageKey = GlobalKey();
  final _activityKey = GlobalKey();
  final _conversationKey = GlobalKey();
  final _commentsKey = GlobalKey();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final room = widget.room;
      final focus = widget.focus;
      final typing = widget.commentTyping;
      final activityFocus = focus == LiveRoomFocus.activity && !typing;
      final commentsFocus = focus == LiveRoomFocus.comments || typing;
      final wide =
          SadaLayout.windowMode(context) == SadaWindowMode.expanded &&
          !widget.keyboardOpen;
      final compactStage =
          widget.keyboardOpen ||
          focus != LiveRoomFocus.conversation ||
          (_compactConversationStage ?? (!wide && bounds.maxHeight < 460));
      // Reserve a small readable comments viewport, then let the stage size
      // itself within the remainder. Large system text increases this floor.
      final minimumComments =
          MediaQuery.textScalerOf(context).scale(16) * 4 + Space.xl;
      final stageBudget = (bounds.maxHeight - minimumComments).clamp(
        0.0,
        bounds.maxHeight,
      );
      final showPresence = wide || stageBudget >= Space.xxxxl;
      final showStageTools = !widget.keyboardOpen && showPresence;
      final hasActivity = room.activity != null;

      final activity = Visibility(
        visible: !commentsFocus || stageBudget >= Space.xxxxl,
        maintainState: true,
        child: LiveActivityPanel(
          widget.voice,
          room,
          widget.currentUserId,
          key: _activityKey,
          onOpenFocus: activityFocus
              ? null
              : () => widget.onFocusChanged(LiveRoomFocus.activity),
        ),
      );
      final stage = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (commentsFocus) activity,
          Visibility(
            visible: showPresence,
            maintainState: true,
            child: RoomReactionStage(
              bursts: showStageTools && !commentsFocus
                  ? widget.voice.reactionBursts
                  : const [],
              child: StageSpeakers(
                key: _stageKey,
                voice: widget.voice,
                room: room,
                currentUserId: widget.currentUserId,
                imageOrigin: widget.imageOrigin,
                compact: compactStage,
              ),
            ),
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
                    if (focus != LiveRoomFocus.conversation) {
                      widget.onFocusChanged(LiveRoomFocus.conversation);
                    }
                    setState(() => _compactConversationStage = !compactStage);
                  },
                  icon: Icon(
                    compactStage ? Icons.unfold_more : Icons.unfold_less,
                  ),
                ),
              ],
            ),
          if (!commentsFocus && !activityFocus) ...[
            if (hasActivity) const SizedBox(height: Space.xs),
            activity,
          ],
          if (activityFocus)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('room-return-to-conversation'),
                onPressed: () =>
                    widget.onFocusChanged(LiveRoomFocus.conversation),
                icon: const Icon(Icons.close_fullscreen),
                label: Text(context.l.roomFocusConversation),
              ),
            ),
          if (!commentsFocus && activityFocus) ...[
            const SizedBox(height: Space.xs),
            activity,
          ],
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
        showPoll: !commentsFocus,
        showContext: !typing && !activityFocus,
        commentsFocused: focus == LiveRoomFocus.comments,
        onToggleCommentsFocus: widget.keyboardOpen
            ? null
            : () => widget.onFocusChanged(
                focus == LiveRoomFocus.comments
                    ? LiveRoomFocus.conversation
                    : LiveRoomFocus.comments,
              ),
        nativeLanguage: widget.nativeLanguage,
        onReplySelected: widget.onReplySelected,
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
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                child: stage,
              ),
            ),
            const SizedBox(width: Space.lg),
            Expanded(child: conversation),
          ],
        );
      }
      if (activityFocus) {
        return SingleChildScrollView(
          key: const ValueKey('live-room-activity-focus'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [stage, conversation],
          ),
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
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: stageBudget.toDouble()),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
              child: stage,
            ),
          ),
          Expanded(child: conversation),
        ],
      );
    },
  );
}
