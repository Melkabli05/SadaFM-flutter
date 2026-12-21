import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_name.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';

class StageSpeakers extends StatefulWidget {
  const StageSpeakers({
    required this.voice,
    required this.room,
    required this.currentUserId,
    this.imageOrigin,
    this.compact = false,
    this.summaryOnly = false,
    this.allSpeakers = false,
    this.onShowAll,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final Uri? imageOrigin;
  final bool compact, summaryOnly, allSpeakers;
  final VoidCallback? onShowAll;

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
      if (speakers.isEmpty) return _StageHeading(room: room);
      if (widget.compact) {
        return KeyedSubtree(
          key: const ValueKey('room-speaker-stage-compact'),
          child: ListenableBuilder(
            listenable: Listenable.merge({
              widget.voice,
              for (final speaker in speakers)
                ?widget.voice.participantListenable(speaker.id),
            }),
            builder: (context, _) {
              // The full stage never moves. In a compact viewport show the actual
              // active speaker, falling back to the first stable seat.
              final featured =
                  speakers
                      .where(
                        (speaker) =>
                            !widget.voice.reconnecting &&
                            !room.hostMuted(speaker.id) &&
                            widget.voice.participantIsMuted(speaker.id) !=
                                true &&
                            widget.voice.participantIsSpeaking(speaker.id) ==
                                true,
                      )
                      .firstOrNull ??
                  speakers.first;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _CompactStageSummary(
                          voice: widget.voice,
                          room: room,
                          speaker: featured,
                          currentUserId: widget.currentUserId,
                          imageOrigin: widget.imageOrigin,
                        ),
                      ),
                      if (widget.summaryOnly && widget.onShowAll != null)
                        IconButton(
                          tooltip: context.l.roomSeeAllSpeakers,
                          icon: const Icon(Icons.groups_outlined),
                          onPressed: widget.onShowAll,
                        ),
                    ],
                  ),
                  if (speakers.length > 1 && !widget.summaryOnly)
                    _StagePreview(
                      voice: widget.voice,
                      room: room,
                      speakers: speakers
                          .where((speaker) => speaker.id != featured.id)
                          .toList(),
                      currentUserId: widget.currentUserId,
                      imageOrigin: widget.imageOrigin,
                    ),
                ],
              );
            },
          ),
        );
      }

      final largeText = SadaLayout.stacksForLargeText(context);
      final columns = stageColumnCount(
        constraints.maxWidth,
        speakers.length,
        largeText,
      );
      const spacing = Space.xs;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      final phone = constraints.maxWidth < 440;
      final avatarRadius = speakers.length == 1
          ? (phone ? 28.0 : 38.0)
          : (width * .33).clamp(20.0, phone ? 28.0 : 30.0);
      final previewLimit = columns * 2;

      Widget tiles(Iterable<RoomSpeaker> visible) => Wrap(
        alignment: WrapAlignment.center,
        spacing: spacing,
        runSpacing: Space.xs,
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
          _StageHeading(room: room),
          tiles(widget.allSpeakers ? speakers : speakers.take(previewLimit)),
          if (!widget.allSpeakers && speakers.length > previewLimit) ...[
            ListenableBuilder(
              listenable: Listenable.merge({
                widget.voice,
                for (final speaker in speakers.skip(previewLimit))
                  ?widget.voice.participantListenable(speaker.id),
              }),
              builder: (context, _) {
                final active = _showAll || widget.voice.reconnecting
                    ? null
                    : speakers
                          .skip(previewLimit)
                          .where(
                            (speaker) =>
                                !room.hostMuted(speaker.id) &&
                                widget.voice.participantIsMuted(speaker.id) !=
                                    true &&
                                widget.voice.participantIsSpeaking(
                                      speaker.id,
                                    ) ==
                                    true,
                          )
                          .firstOrNull;
                final hidden = MaterialLocalizations.of(context)
                    .formatDecimal(speakers.length - previewLimit);
                return TextButton(
                  key: const ValueKey('room-toggle-speaker-preview'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed:
                      widget.onShowAll ??
                      () => setState(() => _showAll = !_showAll),
                  child: Row(
                    children: [
                      Icon(
                        _showAll ? Icons.expand_less : Icons.groups_outlined,
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(
                        child: Text(
                          _showAll
                              ? context.l.roomShowFewerSpeakers
                              : '${context.l.roomSeeAllSpeakers} · +$hidden',
                        ),
                      ),
                      if (active != null) ...[
                        const SizedBox(width: Space.xs),
                        Flexible(
                          child: Text(
                            '${active.name ?? context.l.participant} · ${context.l.speaking}',
                            key: const ValueKey('room-hidden-active-speaker'),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: context.text.labelSmall,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            if (_showAll) tiles(speakers.skip(previewLimit)),
          ],
        ],
      );
    },
  );
}

/// Open the complete roster immediately, preserving the active voice session.
Future<void> showRoomStageRoster({
  required BuildContext context,
  required LiveVoice voice,
  required JoinedRoom room,
  required String currentUserId,
  required Uri? imageOrigin,
}) => showRoomSessionSheet<void>(
  context: context,
  voice: voice,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: .82,
    child: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: voice,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(Space.md),
          children: [
            StageSpeakers(
              voice: voice,
              room: voice.joined ?? room,
              currentUserId: currentUserId,
              imageOrigin: imageOrigin,
              allSpeakers: true,
            ),
          ],
        ),
      ),
    ),
  ),
);

class _StageHeading extends StatelessWidget {
  const _StageHeading({required this.room});
  final JoinedRoom room;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(top: Space.xs, bottom: Space.xs),
      child: Text(
        '${context.l.stage} · ${MaterialLocalizations.of(context).formatDecimal(room.speakers.length)}/${MaterialLocalizations.of(context).formatDecimal(room.maxStageSeats)}',
        style: context.text.titleSmall,
      ),
    ),
  );
}

/// The LiveVoice countdown is already synchronized with the server clock.
class _ShortTurnBadge extends StatelessWidget {
  const _ShortTurnBadge(this.seconds);
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.coral.colors(context.colors);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tone.container,
        shape: SadaShapes.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.xs,
          vertical: Space.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xxs,
          children: [
            Icon(Icons.timer_outlined, color: tone.onContainer, size: 12),
            Text(
              MaterialLocalizations.of(context).formatDecimal(seconds),
              style: context.text.labelSmall?.copyWith(
                color: tone.onContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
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
      final hostMuted = room.hostMuted(speaker.id);
      final muted = hostMuted ? true : voice.participantIsMuted(speaker.id);
      final speaking =
          !voice.reconnecting &&
          muted != true &&
          voice.participantIsSpeaking(speaker.id) == true;
      final seconds = voice.microMicSecondsRemaining(speaker.id);
      final shortTurn = seconds == null
          ? null
          : context.l.microMicSecondsLeft(seconds);
      final largeText = SadaLayout.stacksForLargeText(context);
      final role = speaker.id == room.hostId
          ? context.l.host
          : room.moderators.contains(speaker.id)
          ? context.l.moderatorRole
          : null;
      final status = hostMuted
          ? context.l.roomBannerMutedByHost
          : speaking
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
        room.maxStageSeats,
        room.audienceCount,
      );

      return Semantics(
        button: true,
        label: [name, ?role, ?status, ?turn, ?shortTurn, presence].join(', '),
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
                  RoomSpeakingRing(
                    key: ValueKey('room-speaking-ring-${speaker.id}'),
                    speaking: speaking,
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
                        if (speaker.id == room.hostId)
                          RoomHostName(name)
                        else
                          Text(
                            status == null ? name : '$name · $status',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleSmall,
                          ),
                        Text(
                          largeText && shortTurn != null
                              ? '$presence · $shortTurn'
                              : presence,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (seconds != null && !largeText) _ShortTurnBadge(seconds),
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
                          ? context.colors.primary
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
            final hostMuted = room.hostMuted(speaker.id);
            final muted = hostMuted
                ? true
                : voice.participantIsMuted(speaker.id);
            final speaking =
                !voice.reconnecting &&
                muted != true &&
                voice.participantIsSpeaking(speaker.id) == true;
            final seconds = voice.microMicSecondsRemaining(speaker.id);
            final turn = room.activityTurnUserId == speaker.id;
            return IconButton(
              key: ValueKey('room-compact-speaker-${speaker.id}'),
              tooltip: [
                name,
                if (hostMuted)
                  context.l.roomBannerMutedByHost
                else if (muted == true)
                  context.l.micOff
                else if (speaking)
                  context.l.speaking,
                if (seconds != null) context.l.microMicSecondsLeft(seconds),
                if (turn)
                  speaker.id == currentUserId
                      ? context.l.activityYourTurn
                      : context.l.activityTurn,
              ].join(', '),
              icon: Badge(
                isLabelVisible: turn || speaking || muted == true,
                backgroundColor: turn
                    ? context.colors.tertiaryContainer
                    : context.colors.primaryContainer,
                label: Icon(
                  muted == true
                      ? Icons.mic_off_outlined
                      : turn
                      ? Icons.interests_outlined
                      : Icons.graphic_eq,
                  size: 12,
                  color: turn
                      ? context.colors.onTertiaryContainer
                      : context.colors.onPrimaryContainer,
                ),
                child: RoomSpeakingRing(
                  key: ValueKey('room-speaking-ring-${speaker.id}'),
                  speaking: speaking,
                  child: PersonAvatar(
                    name,
                    radius: 15,
                    imageUrl: speaker.avatarUrl,
                    imageOrigin: imageOrigin,
                  ),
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
      final hostMuted = room.hostMuted(speaker.id);
      final microphoneMuted = hostMuted
          ? true
          : voice.participantIsMuted(speaker.id);
      final speaking =
          !voice.reconnecting &&
          microphoneMuted != true &&
          voice.participantIsSpeaking(speaker.id) == true;
      final seconds = voice.microMicSecondsRemaining(speaker.id);
      final shortTurn = seconds == null
          ? null
          : context.l.microMicSecondsLeft(seconds);
      final role = _roleLabel(context);
      final status = hostMuted
          ? context.l.roomBannerMutedByHost
          : speaking
          ? context.l.speaking
          : microphoneMuted == null
          ? null
          : microphoneMuted
          ? context.l.micOff
          : context.l.micOn;
      final name = speaker.name ?? context.l.participant;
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
            label: [name, ?role, ?status, ?turn, ?shortTurn].join(', '),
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
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          RoomSpeakingRing(
                            key: ValueKey('room-speaking-ring-${speaker.id}'),
                            speaking: speaking,
                            child: PersonAvatar(
                              name,
                              radius: avatarRadius,
                              imageUrl: speaker.avatarUrl,
                              imageOrigin: imageOrigin,
                            ),
                          ),
                          if (seconds != null)
                            PositionedDirectional(
                              start: -2,
                              top: -2,
                              child: _ShortTurnBadge(seconds),
                            ),
                          if (hasTurn)
                            const PositionedDirectional(
                              end: -2,
                              top: -2,
                              child: _StageTurnMark(),
                            ),
                          PositionedDirectional(
                            end: -2,
                            bottom: -2,
                            child: RoomSpeakerStateBadge(
                              speaking: speaking,
                              muted: microphoneMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.xs),
                      if (speaker.id == room.hostId)
                        RoomHostName(name)
                      else
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: Space.xxs,
                          children: [
                            if (role != null)
                              Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: context.colors.primary,
                              ),
                            Flexible(
                              child: Text(
                                name,
                                textAlign: TextAlign.center,
                                maxLines: SadaLayout.stacksForLargeText(context)
                                    ? 2
                                    : 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.labelLarge,
                              ),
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
