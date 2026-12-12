import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_details.dart';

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
  Widget build(BuildContext context) {
    final raisedHands = room.queue;
    final canManageRoom = voice.fresh && !voice.busy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (room.canManage && raisedHands.isNotEmpty)
          _RaisedHands(
            voice: voice,
            room: room,
            members: raisedHands,
            canManageRoom: canManageRoom,
            imageOrigin: imageOrigin,
          ),
        if (room.audienceCount > 0)
          _AudiencePreview(
            voice: voice,
            room: room,
            currentUserId: currentUserId,
            canManageRoom: canManageRoom,
            imageOrigin: imageOrigin,
          ),
      ],
    );
  }
}

class _RaisedHands extends StatelessWidget {
  const _RaisedHands({
    required this.voice,
    required this.room,
    required this.members,
    required this.canManageRoom,
    required this.imageOrigin,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final List<RoomSpeaker> members;
  final bool canManageRoom;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    initiallyExpanded: true,
    title: Text(context.l.raisedHands),
    children: [
      for (final member in members)
        ListTile(
          leading: PersonAvatar(
            member.name ?? context.l.participant,
            imageUrl: member.avatarUrl,
            imageOrigin: imageOrigin,
          ),
          title: Text(member.name ?? context.l.participant),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ?roomMemberNativeLanguageSubtitle(context, member),
              Wrap(
                children: [
                  TextButton(
                    onPressed: canManageRoom && room.hasSeat
                        ? () => voice.perform(
                            (roomId) => voice.api.approve(roomId, member.id),
                          )
                        : null,
                    child: Text(context.l.bringToStage),
                  ),
                  TextButton(
                    onPressed: canManageRoom
                        ? () => voice.perform(
                            (roomId) => voice.api.lowerHand(roomId, member.id),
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
    required this.canManageRoom,
    required this.imageOrigin,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final bool canManageRoom;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: const ValueKey('room-audience-preview'),
    title: Text(context.l.listeners),
    subtitle: Text('${room.audience.length} / ${room.audienceCount}'),
    children: [
      for (final member in room.audience)
        ListTile(
          leading: PersonAvatar(
            member.name ?? context.l.participant,
            imageUrl: member.avatarUrl,
            imageOrigin: imageOrigin,
          ),
          title: Text(member.name ?? context.l.participant),
          subtitle: roomMemberNativeLanguageSubtitle(context, member),
          trailing: RoomMemberActions(
            voice: voice,
            room: room,
            currentUserId: currentUserId,
            member: member,
            onStage: false,
          ),
        ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: canManageRoom ? () => _showAudience(context) : null,
          icon: const Icon(Icons.groups_outlined),
          label: Text(context.l.viewAllListeners),
        ),
      ),
    ],
  );

  Future<void> _showAudience(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (_) => RoomAudienceSheet(
          voice: voice,
          room: room,
          currentUserId: currentUserId,
          imageOrigin: imageOrigin,
        ),
      );
}
