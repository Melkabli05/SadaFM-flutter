import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = SadaLayout.stacksForLargeText(context);
      final columns = largeText
          ? (constraints.maxWidth < 220 ? 1 : 2)
          : switch (constraints.maxWidth) {
              >= 620 => 4,
              >= 420 => 3,
              _ => 2,
            };
      final spacing = Space.sm;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final speaker in room.speakers)
            SizedBox(
              width: width,
              child: _SpeakerCard(
                key: ValueKey('room-speaker-${speaker.id}'),
                voice: voice,
                room: room,
                speaker: speaker,
                currentUserId: currentUserId,
                imageOrigin: imageOrigin,
              ),
            ),
        ],
      );
    },
  );
}

class _SpeakerCard extends StatelessWidget {
  const _SpeakerCard({
    required this.voice,
    required this.room,
    required this.speaker,
    required this.currentUserId,
    required this.imageOrigin,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final RoomSpeaker speaker;
  final String currentUserId;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: voice.participantListenable(speaker.id) ?? voice,
    builder: (context, _) {
      final speaking = voice.participantIsSpeaking(speaker.id) == true;
      final microphoneMuted = voice.participantIsMuted(speaker.id);
      final background = speaking
          ? context.colors.primaryContainer
          : context.colors.surfaceContainerLow;
      final foreground = speaking
          ? context.colors.onPrimaryContainer
          : context.colors.onSurface;
      final status = speaking
          ? context.l.speaking
          : microphoneMuted == null
          ? null
          : microphoneMuted
          ? context.l.micOff
          : context.l.micOn;
      final role = _roleLabel(context);
      final nativeLanguage = roomMemberNativeLanguageSubtitle(context, speaker);
      final hasMicroMicSeat = voice.isMicroMicSeat(speaker.id);
      final secondsRemaining = voice.microMicSecondsRemaining(speaker.id);
      final name = speaker.name ?? context.l.participant;

      return AnimatedContainer(
        duration: SadaMotion.duration(context, SadaMotion.fast),
        curve: SadaMotion.curve,
        decoration: ShapeDecoration(color: background, shape: SadaShapes.large),
        padding: const EdgeInsets.all(Space.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                RoomMemberActions(
                  voice: voice,
                  room: room,
                  currentUserId: currentUserId,
                  member: speaker,
                  onStage: true,
                ),
              ],
            ),
            PersonAvatar(
              name,
              radius: 30,
              imageUrl: speaker.avatarUrl,
              imageOrigin: imageOrigin,
            ),
            const SizedBox(height: Space.xs),
            Text(
              name,
              textAlign: TextAlign.center,
              style: context.text.titleSmall?.copyWith(color: foreground),
            ),
            if (role != null || hasMicroMicSeat || nativeLanguage != null) ...[
              const SizedBox(height: Space.xs),
              if (role != null)
                Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall?.copyWith(
                    color: speaking
                        ? foreground
                        : context.colors.onSurfaceVariant,
                  ),
                ),
              if (hasMicroMicSeat)
                Text(
                  secondsRemaining == null
                      ? context.l.microMicSpeaker
                      : context.l.microMicSecondsLeft(secondsRemaining),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall?.copyWith(
                    color: speaking
                        ? foreground
                        : context.colors.onSurfaceVariant,
                  ),
                ),
              if (nativeLanguage != null)
                DefaultTextStyle(
                  style: context.text.labelSmall!.copyWith(
                    color: speaking
                        ? foreground
                        : context.colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: nativeLanguage,
                ),
            ],
            if (status != null) ...[
              const SizedBox(height: Space.xs),
              Semantics(
                key: ValueKey('room-speaker-status-${speaker.id}'),
                label: status,
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        speaking
                            ? Icons.graphic_eq
                            : microphoneMuted == true
                            ? Icons.mic_off_outlined
                            : Icons.mic_none_outlined,
                        size: 16,
                        color: speaking ? foreground : context.colors.primary,
                      ),
                      const SizedBox(width: Space.xs),
                      Flexible(
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelMedium?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );

  String? _roleLabel(BuildContext context) {
    if (speaker.id == room.hostId) return context.l.host;
    if (room.moderators.contains(speaker.id)) return context.l.moderatorRole;
    return null;
  }
}
