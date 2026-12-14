import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';

class LiveRoomMainContent extends StatelessWidget {
  const LiveRoomMainContent({
    required this.voice,
    required this.room,
    required this.currentUserId,
    required this.imageOrigin,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final Uri imageOrigin;

  @override
  Widget build(BuildContext context) {
    final stage = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(context.l.stage),
        const SizedBox(height: Space.md),
        StageSpeakers(
          voice: voice,
          room: room,
          currentUserId: currentUserId,
          imageOrigin: imageOrigin,
        ),
        StagePeople(
          voice: voice,
          room: room,
          currentUserId: currentUserId,
          imageOrigin: imageOrigin,
        ),
        LiveActivityPanel(voice, room, currentUserId),
      ],
    );
    final conversation = LiveConversation(
      key: ValueKey('room-conversation-${room.room.id}'),
      voice: voice,
      room: room,
      myId: currentUserId,
    );

    if (SadaLayout.windowMode(context) == SadaWindowMode.expanded) {
      return Row(
        key: const ValueKey('live-room-expanded-content'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: stage),
          const SizedBox(width: Space.xl),
          Expanded(child: conversation),
        ],
      );
    }

    return Column(
      key: const ValueKey('live-room-stacked-content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        stage,
        const SizedBox(height: Space.xl),
        conversation,
      ],
    );
  }
}
