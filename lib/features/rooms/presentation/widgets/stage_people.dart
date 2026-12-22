import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_rail.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_details.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_tile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';

class StagePeople extends StatelessWidget {
  const StagePeople({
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
  Widget build(BuildContext context) => room.audienceCount == 0
      ? const SizedBox.shrink()
      : _AudiencePreview(
          voice: voice,
          room: room,
          currentUserId: currentUserId,
          imageOrigin: imageOrigin,
        );
}

class RoomRaisedHands extends StatelessWidget {
  const RoomRaisedHands({
    required this.voice,
    required this.room,
    required this.members,
    required this.canManageRoom,
    required this.imageOrigin,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final List<RoomSpeaker> members;
  final bool canManageRoom;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ListTile(
        title: Text(context.l.raisedHands),
        titleTextStyle: context.text.roomSheetTitle,
        trailing: members.isEmpty ? null : Badge.count(count: members.length),
      ),
      if (members.isEmpty)
        Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Text(context.l.noRequests, style: context.text.bodyMedium),
        )
      else if (!room.hasSeat)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          child: Semantics(
            liveRegion: true,
            child: Text(
              context.l.stageAtCapacity,
              style: context.text.bodySmall,
            ),
          ),
        ),
      for (final member in members)
        RoomParticipantTile(
          participant: member,
          imageOrigin: imageOrigin,
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ?roomMemberNativeLanguageSubtitle(context, member),
              Wrap(
                children: [
                  TextButton(
                    onPressed:
                        canManageRoom &&
                            voice.canRespondToRaisedHand(
                              room.room.id,
                              member.id,
                              approve: true,
                            )
                        ? () => voice.respondToRaisedHand(
                            room.room.id,
                            member.id,
                            approve: true,
                          )
                        : null,
                    child: Text(context.l.bringToStage),
                  ),
                  TextButton(
                    onPressed:
                        canManageRoom &&
                            voice.canRespondToRaisedHand(
                              room.room.id,
                              member.id,
                              approve: false,
                            )
                        ? () => voice.respondToRaisedHand(
                            room.room.id,
                            member.id,
                            approve: false,
                          )
                        : null,
                    child: Text(context.l.decline),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}

class _AudiencePreview extends StatelessWidget {
  const _AudiencePreview({
    required this.voice,
    required this.room,
    required this.currentUserId,
    required this.imageOrigin,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) {
    final members = room.audience;
    return RoomAudienceRail(
      key: const ValueKey('room-audience-preview'),
      count: room.audienceCount,
      avatarCount: members.length,
      onViewAll: () => showRoomAudienceRoster(
        context: context,
        voice: voice,
        room: room,
        currentUserId: currentUserId,
        imageOrigin: imageOrigin,
      ),
      avatarBuilder: (context, index) {
        final member = members[index];
        return RoomAudienceAvatar(
          key: ValueKey('room-audience-profile-${member.id}'),
          name: member.name ?? context.l.participant,
          imageUrl: member.avatarUrl,
          imageOrigin: imageOrigin,
          onPressed: () => showRoomParticipantQuickSheet(
            context,
            voice: voice,
            room: room,
            participant: member,
            currentUserId: currentUserId,
            imageOrigin: imageOrigin,
          ),
        );
      },
    );
  }
}

Future<void> showRoomAudienceRoster({
  required BuildContext context,
  required LiveVoice voice,
  required JoinedRoom room,
  required String currentUserId,
  required Uri? imageOrigin,
}) => showRoomSessionSheet<void>(
  context: context,
  voice: voice,
  adaptiveSheet: true,
  isScrollControlled: true,
  builder: (_) => RoomAudienceSheet(
    voice: voice,
    room: voice.joined ?? room,
    currentUserId: currentUserId,
    imageOrigin: imageOrigin,
  ),
);
