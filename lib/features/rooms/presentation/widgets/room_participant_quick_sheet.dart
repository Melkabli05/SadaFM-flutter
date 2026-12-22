import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_details.dart';

Future<void> showRoomParticipantQuickSheet(
  BuildContext context, {
  required LiveVoice voice,
  required JoinedRoom room,
  required RoomSpeaker participant,
  required String currentUserId,
  required Uri? imageOrigin,
  bool loadedAudienceMember = false,
  void Function(String)? onKicked,
}) => showRoomSessionSheet<void>(
  context: context,
  voice: voice,
  adaptiveSheet: true,
  showDragHandle: true,
  builder: (sheetContext) => RoomParticipantQuickSheet(
    voice: voice,
    room: room,
    participant: participant,
    currentUserId: currentUserId,
    imageOrigin: imageOrigin,
    loadedAudienceMember: loadedAudienceMember,
    onKicked: onKicked,
    onOpenProfile: () {
      Navigator.pop(sheetContext);
      context.push('/people/${Uri.encodeComponent(participant.id)}');
    },
  ),
);

class RoomParticipantQuickSheet extends StatelessWidget {
  const RoomParticipantQuickSheet({
    required this.voice,
    required this.room,
    required this.participant,
    required this.currentUserId,
    required this.imageOrigin,
    this.loadedAudienceMember = false,
    this.onKicked,
    required this.onOpenProfile,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final RoomSpeaker participant;
  final String currentUserId;
  final Uri? imageOrigin;
  final bool loadedAudienceMember;
  final void Function(String)? onKicked;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: voice,
    builder: (context, _) {
      final name = participant.name ?? context.l.participant;
      final currentRoom = voice.joined;
      final onStage = currentRoom?.participantOnStage(
        participant.id,
        loadedAudienceMember: loadedAudienceMember,
      );
      final role = onStage == null
          ? context.l.participant
          : participant.id == currentRoom?.hostId
          ? context.l.host
          : currentRoom!.moderators.contains(participant.id)
          ? context.l.moderatorRole
          : onStage
          ? context.l.stage
          : context.l.listeners;

      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.lg,
            Space.sm,
            Space.lg,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: PersonAvatar(
                      name,
                      radius: 24,
                      imageUrl: participant.avatarUrl,
                      imageOrigin: imageOrigin,
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: context.text.roomSheetTitle),
                        Text(
                          role,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RoomMemberActions(
                    voice: voice,
                    room: room,
                    currentUserId: currentUserId,
                    member: participant,
                    loadedAudienceMember: loadedAudienceMember,
                    onKicked: onKicked,
                  ),
                ],
              ),
              if (roomMemberNativeLanguageSubtitle(context, participant)
                  case final subtitle?) ...[
                const SizedBox(height: Space.md),
                subtitle,
              ],
              const SizedBox(height: Space.md),
              FilledButton.tonalIcon(
                style: context.tonalActionStyle,
                onPressed: onOpenProfile,
                icon: const Icon(Icons.person_outline),
                label: Text(context.l.profile),
              ),
            ],
          ),
        ),
      );
    },
  );
}
