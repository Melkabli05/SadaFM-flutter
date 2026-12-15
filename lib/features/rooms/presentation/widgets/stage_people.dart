import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_details.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_tile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';

class StagePeople extends StatelessWidget {
  const StagePeople({
    required this.voice,
    required this.room,
    required this.currentUserId,
    this.imageOrigin,
    this.compact = false,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final Uri? imageOrigin;
  final bool compact;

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
            currentUserId: currentUserId,
            canManageRoom: canManageRoom,
            imageOrigin: imageOrigin,
          ),
        if (room.audienceCount > 0)
          _AudiencePreview(
            compact: compact,
            voice: voice,
            room: room,
            currentUserId: currentUserId,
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
    required this.currentUserId,
    required this.canManageRoom,
    required this.imageOrigin,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final List<RoomSpeaker> members;
  final String currentUserId;
  final bool canManageRoom;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: PageStorageKey('room-raised-hands-${room.room.id}'),
    title: Row(
      children: [
        Expanded(child: Text(context.l.raisedHands)),
        const SizedBox(width: Space.xs),
        Badge.count(count: members.length),
      ],
    ),
    children: [
      for (final member in members)
        RoomParticipantTile(
          participant: member,
          imageOrigin: imageOrigin,
          onTap: () => showRoomParticipantQuickSheet(
            context,
            voice: voice,
            room: room,
            participant: member,
            currentUserId: currentUserId,
            imageOrigin: imageOrigin,
            onStage: false,
          ),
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
    required this.imageOrigin,
    required this.compact,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final Uri? imageOrigin;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size.square(Space.xxxxl),
          ),
          onPressed: () => _showAudience(context),
          icon: const Icon(Icons.groups_outlined),
          label: Text(context.l.viewAllListeners),
        ),
      );
    }
    final visibleMembers = room.audience.take(5).toList();
    final overflow = (room.audienceCount - visibleMembers.length)
        .clamp(0, room.audienceCount)
        .toInt();

    return KeyedSubtree(
      key: const ValueKey('room-audience-preview'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l.listeners, style: context.text.titleSmall),
                Text(
                  '${room.audienceCount}',
                  style: context.text.labelMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: visibleMembers.length + (overflow > 0 ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == visibleMembers.length) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: Space.xs,
                            end: Space.sm,
                          ),
                          child: Text(
                            '+$overflow',
                            style: context.text.labelMedium?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    }
                    final member = visibleMembers[index];
                    final name = member.name ?? context.l.participant;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: Space.xs),
                      child: IconButton(
                        key: ValueKey('room-audience-profile-${member.id}'),
                        tooltip: name,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        onPressed: () => showRoomParticipantQuickSheet(
                          context,
                          voice: voice,
                          room: room,
                          participant: member,
                          currentUserId: currentUserId,
                          imageOrigin: imageOrigin,
                          onStage: false,
                        ),
                        icon: PersonAvatar(
                          name,
                          radius: 16,
                          imageUrl: member.avatarUrl,
                          imageOrigin: imageOrigin,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            IconButton(
              tooltip: context.l.viewAllListeners,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              onPressed: () => _showAudience(context),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAudience(BuildContext context) =>
      showRoomSessionSheet<void>(
        context: context,
        voice: voice,
        isScrollControlled: true,
        builder: (_) => RoomAudienceSheet(
          voice: voice,
          room: room,
          currentUserId: currentUserId,
          imageOrigin: imageOrigin,
        ),
      );
}
