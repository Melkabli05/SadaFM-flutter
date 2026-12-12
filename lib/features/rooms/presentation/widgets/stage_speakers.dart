import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_details.dart';

class StageSpeakers extends StatelessWidget {
  const StageSpeakers({
    required this.voice,
    required this.room,
    required this.currentUserId,
    this.imageOrigin,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final speaker in room.speakers)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: PersonAvatar(
            speaker.name ?? context.l.participant,
            imageUrl: speaker.avatarUrl,
            imageOrigin: imageOrigin,
          ),
          title: Text(speaker.name ?? context.l.participant),
          subtitle: _speakerSubtitle(context, speaker),
          trailing: RoomMemberActions(
            voice: voice,
            room: room,
            currentUserId: currentUserId,
            member: speaker,
            onStage: true,
          ),
        ),
    ],
  );

  Widget? _speakerSubtitle(BuildContext context, RoomSpeaker speaker) {
    final role = speaker.id == room.hostId
        ? context.l.host
        : room.moderators.contains(speaker.id)
        ? context.l.moderatorRole
        : null;
    final hasMicroMicSeat = voice.isMicroMicSeat(speaker.id);
    final nativeLanguage = roomMemberNativeLanguageSubtitle(context, speaker);
    if (role == null && !hasMicroMicSeat && nativeLanguage == null) return null;

    final secondsRemaining = voice.microMicSecondsRemaining(speaker.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (role != null) Text(role),
        if (hasMicroMicSeat)
          Text(
            secondsRemaining == null
                ? context.l.microMicSpeaker
                : context.l.microMicSecondsLeft(secondsRemaining),
          ),
        ?nativeLanguage,
      ],
    );
  }
}
