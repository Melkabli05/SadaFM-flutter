import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';

class StageSpeakers extends StatefulWidget {
  const StageSpeakers({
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
  State<StageSpeakers> createState() => _StageSpeakersState();
}

class _StageSpeakersState extends State<StageSpeakers> {
  bool _showAll = false;

  @override
  void didUpdateWidget(covariant StageSpeakers oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room.room.id != widget.room.room.id) _showAll = false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = widget.room;
      final speakers = room.speakers;
      if (speakers.isEmpty) return const SizedBox.shrink();
      if (widget.compact) {
        return KeyedSubtree(
          key: const ValueKey('room-speaker-stage-compact'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CompactStageSummary(
                voice: widget.voice,
                room: room,
                speaker: speakers.first,
                currentUserId: widget.currentUserId,
                imageOrigin: widget.imageOrigin,
              ),
              if (speakers.length > 1)
                _StagePreview(
                  voice: widget.voice,
                  room: room,
                  speakers: speakers.skip(1).toList(),
                  currentUserId: widget.currentUserId,
                  imageOrigin: widget.imageOrigin,
                ),
            ],
          ),
        );
      }

      final largeText = SadaLayout.stacksForLargeText(context);
      final columns = _columnCount(
        constraints.maxWidth,
        speakers.length,
        largeText,
      );
      const spacing = Space.xs;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      final avatarRadius = speakers.length == 1
          ? 38.0
          : (width * .32).clamp(24.0, 30.0).toDouble();
      final previewLimit = columns * 2;

      Widget tiles(Iterable<RoomSpeaker> visible) => Wrap(
        alignment: WrapAlignment.center,
        spacing: spacing,
        runSpacing: Space.md,
        children: [
          for (final speaker in visible)
            SizedBox(
              width: width,
              child: _StageParticipant(
                key: ValueKey('room-speaker-${speaker.id}'),
                voice: widget.voice,
                room: room,
                speaker: speaker,
                currentUserId: widget.currentUserId,
                imageOrigin: widget.imageOrigin,
                avatarRadius: avatarRadius,
              ),
            ),
        ],
      );

      return Column(
        key: const ValueKey('room-speaker-stage-full'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tiles(speakers.take(previewLimit)),
          if (speakers.length > previewLimit) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('room-toggle-speaker-preview'),
                style: TextButton.styleFrom(
                  minimumSize: const Size.square(Space.xxxxl),
                ),
                onPressed: () => setState(() => _showAll = !_showAll),
                icon: Icon(_showAll ? Icons.expand_less : Icons.expand_more),
                label: Text(
                  _showAll
                      ? context.l.roomShowFewerSpeakers
                      : context.l.roomSeeAllSpeakers,
                ),
              ),
            ),
            if (_showAll) tiles(speakers.skip(previewLimit)),
          ],
        ],
      );
    },
  );

  int _columnCount(double width, int participantCount, bool largeText) {
    if (largeText) return width < 260 ? 1 : 2;
    if (participantCount <= 2) return participantCount;
    if (participantCount <= 4) return width < 260 ? 2 : participantCount;
    if (participantCount <= 6) return width < 260 ? 2 : 3;
    return width < 270 ? 3 : 4;
  }
}

class _CompactStageSummary extends StatelessWidget {
  const _CompactStageSummary({
    required this.voice,
    required this.room,
    required this.speaker,
    required this.currentUserId,
    required this.imageOrigin,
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
      final name = speaker.name ?? context.l.participant;
      final speaking = voice.participantIsSpeaking(speaker.id) == true;
      final muted = voice.participantIsMuted(speaker.id);
      final role = speaker.id == room.hostId
          ? context.l.host
          : room.moderators.contains(speaker.id)
          ? context.l.moderatorRole
          : null;
      final status = speaking
          ? context.l.speaking
          : muted == null
          ? null
          : muted
          ? context.l.micOff
          : context.l.micOn;
      final hasTurn = speaker.id == room.activityTurnUserId;
      final turn = hasTurn
          ? (speaker.id == currentUserId
                ? context.l.activityYourTurn
                : context.l.activityTurn)
          : null;
      final presence = context.l.roomStagePresence(
        room.speakers.length,
        room.audienceCount,
      );

      return Semantics(
        button: true,
        label: [name, ?role, ?status, ?turn, presence].join(', '),
        child: InkWell(
          key: ValueKey('room-speaker-profile-${speaker.id}'),
          borderRadius: BorderRadius.circular(SadaRadii.extraLarge),
          onTap: () => showRoomParticipantQuickSheet(
            context,
            voice: voice,
            room: room,
            participant: speaker,
            currentUserId: currentUserId,
            imageOrigin: imageOrigin,
            onStage: true,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: SadaMotion.duration(context, SadaMotion.fast),
                    curve: SadaMotion.effectsCurve,
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(Space.xxs),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: speaking
                          ? Border.all(
                              color: SadaAccent.positive
                                  .colors(context.colors)
                                  .ink,
                              width: 2,
                            )
                          : null,
                    ),
                    child: PersonAvatar(
                      name,
                      radius: 20,
                      imageUrl: speaker.avatarUrl,
                      imageOrigin: imageOrigin,
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status == null ? name : '$name · $status',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall,
                        ),
                        Text(
                          presence,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasTurn) const _StageTurnMark(),
                  if (status != null)
                    Icon(
                      speaking
                          ? Icons.graphic_eq
                          : muted == true
                          ? Icons.mic_off_outlined
                          : Icons.mic_none_outlined,
                      size: 20,
                      color: speaking
                          ? SadaAccent.positive.colors(context.colors).ink
                          : context.colors.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _StageTurnMark extends StatelessWidget {
  const _StageTurnMark();

  @override
  Widget build(BuildContext context) => Icon(
    Icons.interests_outlined,
    key: const ValueKey('room-activity-turn-mark'),
    color: context.colors.tertiary,
    size: 18,
  );
}

class _StagePreview extends StatelessWidget {
  const _StagePreview({
    required this.voice,
    required this.room,
    required this.speakers,
    required this.currentUserId,
    required this.imageOrigin,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final List<RoomSpeaker> speakers;
  final String currentUserId;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.xs,
    children: [
      for (final speaker in speakers.take(3))
        ListenableBuilder(
          listenable: voice.participantListenable(speaker.id) ?? voice,
          builder: (context, _) {
            final name = speaker.name ?? context.l.participant;
            final speaking = voice.participantIsSpeaking(speaker.id) == true;
            final turn = room.activityTurnUserId == speaker.id;
            return IconButton(
              key: ValueKey('room-compact-speaker-${speaker.id}'),
              tooltip: [
                name,
                if (speaking) context.l.speaking,
                if (turn)
                  speaker.id == currentUserId
                      ? context.l.activityYourTurn
                      : context.l.activityTurn,
              ].join(', '),
              icon: Badge(
                isLabelVisible: turn || speaking,
                backgroundColor: turn
                    ? context.colors.tertiaryContainer
                    : SadaAccent.positive.colors(context.colors).container,
                label: Icon(
                  turn ? Icons.interests_outlined : Icons.graphic_eq,
                  size: 12,
                  color: turn
                      ? context.colors.onTertiaryContainer
                      : SadaAccent.positive.colors(context.colors).onContainer,
                ),
                child: PersonAvatar(
                  name,
                  radius: 15,
                  imageUrl: speaker.avatarUrl,
                  imageOrigin: imageOrigin,
                ),
              ),
              onPressed: () => showRoomParticipantQuickSheet(
                context,
                voice: voice,
                room: room,
                participant: speaker,
                currentUserId: currentUserId,
                imageOrigin: imageOrigin,
                onStage: true,
              ),
            );
          },
        ),
    ],
  );
}

class _StageParticipant extends StatelessWidget {
  const _StageParticipant({
    required this.voice,
    required this.room,
    required this.speaker,
    required this.currentUserId,
    required this.imageOrigin,
    required this.avatarRadius,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final RoomSpeaker speaker;
  final String currentUserId;
  final Uri? imageOrigin;
  final double avatarRadius;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: voice.participantListenable(speaker.id) ?? voice,
    builder: (context, _) {
      final speaking = voice.participantIsSpeaking(speaker.id) == true;
      final microphoneMuted = voice.participantIsMuted(speaker.id);
      final role = _roleLabel(context);
      final status = speaking
          ? context.l.speaking
          : microphoneMuted == null
          ? null
          : microphoneMuted
          ? context.l.micOff
          : context.l.micOn;
      final name = speaker.name ?? context.l.participant;
      final avatarSize = avatarRadius * 2;
      final hasTurn = speaker.id == room.activityTurnUserId;
      final turn = hasTurn
          ? (speaker.id == currentUserId
                ? context.l.activityYourTurn
                : context.l.activityTurn)
          : null;

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            key: ValueKey('room-speaker-status-${speaker.id}'),
            button: true,
            label: [name, ?role, ?status, ?turn].join(', '),
            child: InkWell(
              key: ValueKey('room-speaker-profile-${speaker.id}'),
              borderRadius: BorderRadius.circular(avatarRadius + Space.sm),
              onTap: () => showRoomParticipantQuickSheet(
                context,
                voice: voice,
                room: room,
                participant: speaker,
                currentUserId: currentUserId,
                imageOrigin: imageOrigin,
                onStage: true,
              ),
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.xs,
                    vertical: Space.xs,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: SadaMotion.duration(context, SadaMotion.fast),
                        curve: SadaMotion.effectsCurve,
                        width: avatarSize + Space.xs,
                        height: avatarSize + Space.xs,
                        padding: const EdgeInsets.all(Space.xxs),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: speaking
                              ? Border.all(
                                  color: SadaAccent.positive
                                      .colors(context.colors)
                                      .ink,
                                  width: 2,
                                )
                              : null,
                        ),
                        child: PersonAvatar(
                          name,
                          radius: avatarRadius,
                          imageUrl: speaker.avatarUrl,
                          imageOrigin: imageOrigin,
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        maxLines: SadaLayout.stacksForLargeText(context)
                            ? 2
                            : 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelLarge,
                      ),
                      if (hasTurn) const _StageTurnMark(),
                      if (role != null || status != null)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (role != null)
                              Flexible(
                                child: Text(
                                  role,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.labelSmall?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            if (role != null && status != null)
                              const SizedBox(width: Space.xs),
                            if (status != null)
                              Icon(
                                speaking
                                    ? Icons.graphic_eq
                                    : microphoneMuted == true
                                    ? Icons.mic_off_outlined
                                    : Icons.mic_none_outlined,
                                size: 16,
                                color: speaking
                                    ? SadaAccent.positive
                                          .colors(context.colors)
                                          .ink
                                    : context.colors.onSurfaceVariant,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  String? _roleLabel(BuildContext context) {
    if (speaker.id == room.hostId) return context.l.host;
    if (room.moderators.contains(speaker.id)) return context.l.moderatorRole;
    return null;
  }
}
