import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';

enum LiveRoomFocus { conversation, activity, comments }

class LiveRoomMainContent extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final compactStage = keyboardOpen || focus != LiveRoomFocus.conversation;
    final stage = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StageSpeakers(
          voice: voice,
          room: room,
          currentUserId: currentUserId,
          imageOrigin: imageOrigin,
          compact: compactStage,
        ),
        if (compactStage && focus != LiveRoomFocus.conversation)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('room-show-full-stage'),
              onPressed: () {
                if (keyboardOpen) FocusManager.instance.primaryFocus?.unfocus();
                onFocusChanged(LiveRoomFocus.conversation);
              },
              icon: const Icon(Icons.groups_outlined),
              label: Text(context.l.roomShowFullStage),
            ),
          ),
        if (!compactStage)
          StagePeople(
            voice: voice,
            room: room,
            currentUserId: currentUserId,
            imageOrigin: imageOrigin,
          ),
        const SizedBox(height: Space.xs),
        LiveActivityPanel(
          voice,
          room,
          currentUserId,
          expandedForFocus: focus == LiveRoomFocus.activity && !keyboardOpen,
          showActivityControls:
              focus == LiveRoomFocus.activity && !keyboardOpen,
        ),
      ],
    );
    final conversation = LiveConversation(
      key: ValueKey('room-conversation-${room.room.id}'),
      voice: voice,
      room: room,
      myId: currentUserId,
      imageOrigin: imageOrigin,
      maxVisibleComments: switch (focus) {
        LiveRoomFocus.conversation => keyboardOpen ? 1 : 3,
        LiveRoomFocus.activity => 1,
        LiveRoomFocus.comments => null,
      },
      expandedComments: focus == LiveRoomFocus.comments,
      onViewAllComments: keyboardOpen
          ? null
          : () => onFocusChanged(LiveRoomFocus.comments),
      nativeLanguage: nativeLanguage,
      onReplySelected: onReplySelected,
    );

    if (focus == LiveRoomFocus.comments) {
      final compactStageSummary = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StageSpeakers(
            voice: voice,
            room: room,
            currentUserId: currentUserId,
            imageOrigin: imageOrigin,
            compact: true,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('room-show-full-stage'),
              onPressed: () {
                if (keyboardOpen) FocusManager.instance.primaryFocus?.unfocus();
                onFocusChanged(LiveRoomFocus.conversation);
              },
              icon: const Icon(Icons.groups_outlined),
              label: Text(context.l.roomShowFullStage),
            ),
          ),
        ],
      );
      if (SadaLayout.windowMode(context) == SadaWindowMode.expanded) {
        return Row(
          key: const ValueKey('live-room-expanded-comments'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: compactStageSummary),
            const SizedBox(width: Space.lg),
            Expanded(child: conversation),
          ],
        );
      }
      return Column(
        key: const ValueKey('live-room-comments-focus'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          compactStageSummary,
          Expanded(child: conversation),
        ],
      );
    }

    if (SadaLayout.windowMode(context) == SadaWindowMode.expanded) {
      return SingleChildScrollView(
        child: Row(
          key: const ValueKey('live-room-expanded-content'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: stage),
            const SizedBox(width: Space.lg),
            Expanded(child: conversation),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        key: const ValueKey('live-room-stacked-content'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          stage,
          const SizedBox(height: Space.md),
          conversation,
        ],
      ),
    );
  }
}
