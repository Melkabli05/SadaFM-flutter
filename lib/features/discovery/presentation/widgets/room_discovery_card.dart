import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/data/room_topic_options.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';

class RoomDiscoveryCard extends StatelessWidget {
  const RoomDiscoveryCard({
    required this.room,
    required this.imageOrigin,
    this.nowMillis = 0,
    this.recommended = false,
    this.followedHost = false,
    required this.currentRoom,
    this.membershipConfirmed = false,
    required this.availabilityUnknown,
    required this.joining,
    this.ended = false,
    this.joinBlocked = false,
    required this.pinned,
    required this.onAction,
    this.onTogglePin,
    this.onHide,
    this.onOpenProfile,
    super.key,
  });

  static bool useGrid(BuildContext context, double contentWidth) =>
      contentWidth >= SadaBreakpoints.discoveryGrid &&
      !SadaLayout.stacksForLargeText(context, at: 14);

  final ListedRoom room;
  final Uri imageOrigin;
  final int nowMillis;
  final bool recommended;
  final bool followedHost;
  final bool currentRoom;
  final bool membershipConfirmed;
  final bool availabilityUnknown;
  final bool joining;
  final bool ended;
  final bool joinBlocked;
  final bool pinned;
  final VoidCallback onAction;
  final VoidCallback? onTogglePin;
  final VoidCallback? onHide;
  final ValueChanged<String>? onOpenProfile;

  Future<void> _showPeople(BuildContext context) async {
    final host = room.hostId;
    final preview = host == null
        ? null
        : RoomSpeakerPreview(host, room.host, room.hostAvatarUrl);
    final people = <String, RoomSpeakerPreview>{
      ?host: ?preview,
      for (final speaker in room.speakerProfiles)
        if (speaker.id != host) speaker.id: speaker,
    };
    final selected = await showRoomContentSheet<String>(
      context: context,
      showDragHandle: true,
      wideDialog: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ListView(
          controller: roomSheetScrollController(sheetContext),
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.md,
                0,
                Space.md,
                Space.xs,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  sheetContext.l.roomKnownPeople,
                  style: sheetContext.text.sheetTitle,
                ),
              ),
            ),
            for (final person in people.values)
              ListTile(
                leading: PersonAvatar(
                  person.name ??
                      (person.id == host
                          ? sheetContext.l.host
                          : sheetContext.l.participant),
                  radius: 16,
                  imageUrl: person.avatarUrl,
                  imageOrigin: imageOrigin,
                ),
                title: Text(
                  person.name ??
                      (person.id == host
                          ? sheetContext.l.host
                          : sheetContext.l.participant),
                ),
                subtitle: person.id == host ? Text(sheetContext.l.host) : null,
                onTap: () => Navigator.pop(sheetContext, person.id),
              ),
          ],
        ),
      ),
    );
    if (context.mounted && selected != null) onOpenProfile?.call(selected);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ocean = SadaAccent.ocean.colors(colors);
    final foreground = colors.onSurfaceVariant;
    final titleColor = colors.onSurface;
    final canTapCard = !joining && !ended && !joinBlocked;
    final status = ended
        ? context.l.roomEnded
        : currentRoom
        ? context.l.inThisRoom
        : availabilityUnknown
        ? context.l.liveStatusUnknown
        : null;
    final largeText = SadaLayout.stacksForLargeText(context, at: 14);
    final host = room.host ?? context.l.host;
    final actionLabel = currentRoom
        ? context.l.returnRoom
        : availabilityUnknown
        ? context.l.tryAgain
        : context.l.join;
    final actionName = currentRoom
        ? context.l.roomReturnNamed(room.title)
        : availabilityUnknown
        ? context.l.tryAgain
        : context.l.roomJoinNamed(room.title);
    final engagement = ended || availabilityUnknown ? null : room.engagement;
    final activity = _activityPresentation(context, engagement?.activity);
    final poll = engagement?.hasOpenPoll(nowMillis) == true
        ? _activityPresentation(context, 'POLL')
        : null;

    final topic = room.topic.trim();
    final showPresetTopic =
        topic.isNotEmpty &&
        topic != room.title.trim() &&
        isPresetRoomTopic(topic);
    final showTopicText =
        topic.isNotEmpty && topic != room.title.trim() && !showPresetTopic;
    final canShowPeople =
        onOpenProfile != null &&
        (room.hostId != null || room.speakerProfiles.isNotEmpty);
    final attendance = context.l.roomAttendance(room.count);
    final avatar = PersonAvatar(
      host,
      radius: 16,
      imageUrl: room.hostAvatarUrl,
      imageOrigin: imageOrigin,
    );
    final hostId = room.hostId;
    final hostProfile = onOpenProfile;
    final participants = {
      for (final speaker in room.speakerProfiles)
        if (speaker.id != hostId && speaker.name != room.host)
          speaker.id: speaker,
    }.values.take(5);
    final speakerAvatars = participants.take(3).toList();
    final hostLine = room.host == null
        ? Text(
            attendance,
            style: context.text.bodySmall?.copyWith(color: foreground),
          )
        : Row(
            children: [
              if (hostId != null && hostProfile != null)
                IconButton(
                  onPressed: () => hostProfile(hostId),
                  tooltip: context.l.roomHostedBy(host),
                  icon: avatar,
                )
              else ...[
                avatar,
                const SizedBox(width: Space.sm),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      availabilityUnknown ? context.l.roomHostedBy(host) : host,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall?.copyWith(
                        color: titleColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      availabilityUnknown || ended
                          ? attendance
                          : context.l.host,
                      semanticsLabel: !availabilityUnknown && !ended
                          ? '${context.l.host} · $attendance'
                          : null,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
              if (hostProfile == null &&
                  speakerAvatars.isNotEmpty &&
                  !ended) ...[
                const SizedBox(width: Space.sm),
                _SpeakerAvatarStack(
                  speakers: speakerAvatars,
                  imageOrigin: imageOrigin,
                  cutoutColor: currentRoom
                      ? colors.surfaceContainerLowest
                      : ended
                      ? colors.surfaceContainerLow
                      : colors.surfaceContainer,
                ),
              ],
            ],
          );
    final actionText = Semantics(
      liveRegion: joining,
      child: Text(
        joining ? context.l.joining : actionLabel,
        semanticsLabel: joining
            ? context.l.roomJoiningStatus(room.title)
            : actionName,
        textAlign: TextAlign.center,
      ),
    );
    final action = currentRoom
        ? FilledButton(
            onPressed: canTapCard ? onAction : null,
            child: actionText,
          )
        : FilledButton.tonal(
            style: context.tonalActionStyle,
            onPressed: canTapCard ? onAction : null,
            child: actionText,
          );

    final cardColor = currentRoom
        ? colors.surfaceContainerLowest
        : ended
        ? colors.surfaceContainerLow
        : colors.surfaceContainer;
    final cardShape = currentRoom
        ? SadaShapes.surface.copyWith(
            side: BorderSide(color: colors.primary, width: 1.5),
          )
        : SadaShapes.surface;

    final flagCode = languageFlagCountryCodeFor(room.language);
    // Language and attendance describe the room; they aren't filter buttons.
    final languageMetadata = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Space.xs,
      children: [
        ExcludeSemantics(
          child: flagCode == null
              ? Icon(Icons.language_rounded, size: 14, color: ocean.ink)
              : Flag.fromString(
                  flagCode.toLowerCase(),
                  width: 16,
                  height: 12,
                  fit: BoxFit.fill,
                  borderRadius: 2,
                  replacement: Icon(
                    Icons.language_rounded,
                    size: 14,
                    color: ocean.ink,
                  ),
                ),
        ),
        Flexible(
          child: Text(
            languageLabel(context, room.language),
            style: context.text.labelMedium?.copyWith(color: foreground),
          ),
        ),
      ],
    );

    final card = currentRoom ? Card.outlined : Card.filled;
    return card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: cardColor,
      shape: cardShape,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          room.title,
                          maxLines: largeText ? null : 2,
                          overflow: largeText ? null : TextOverflow.ellipsis,
                          style: context.text.roomTitle?.copyWith(
                            color: titleColor,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Wrap(
                        spacing: Space.xs,
                        runSpacing: Space.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          languageMetadata,
                          if (showPresetTopic) _TopicMetadata(topic: topic),
                          if (!ended && !availabilityUnknown)
                            _ParticipantCountMetadata(
                              count: room.count,
                              semanticsLabel: attendance,
                            ),
                          if (!availabilityUnknown &&
                              !ended &&
                              !currentRoom &&
                              (followedHost || recommended))
                            Text(
                              followedHost
                                  ? context.l.roomRecommendationFollowedHost
                                  : context
                                        .l
                                        .roomRecommendationLearningLanguage,
                              style: context.text.labelSmall?.copyWith(
                                color: foreground,
                              ),
                            ),
                          if (pinned)
                            Tooltip(
                              message: context.l.unpinRoom,
                              child: Icon(
                                Icons.push_pin_outlined,
                                color: foreground,
                                size: 16,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (onTogglePin != null || onHide != null || canShowPeople)
                  SadaContextMenu(
                    tooltip: context.l.roomOptions,
                    items: [
                      if (canShowPeople)
                        SadaMenuAction(
                          icon: Icons.people_outline,
                          label: context.l.roomKnownPeople,
                          onPressed: () => _showPeople(context),
                        ),
                      if (onTogglePin != null)
                        SadaMenuAction(
                          icon: Icons.push_pin_outlined,
                          label: pinned
                              ? context.l.unpinRoom
                              : context.l.pinRoom,
                          onPressed: onTogglePin,
                        ),
                      if (onHide != null)
                        SadaMenuAction(
                          icon: Icons.visibility_off_outlined,
                          label: context.l.notInterested,
                          onPressed: onHide,
                        ),
                    ],
                  ),
              ],
            ),
            if (status != null) const SizedBox(height: Space.xs),
            Align(
              key: const ValueKey('room-availability-cue'),
              alignment: AlignmentDirectional.centerStart,
              child: SadaStateArrival(
                identity: room.id,
                ready: currentRoom && membershipConfirmed && !joining && !ended,
                accent: SadaEnergy.electricAqua,
                child: status == null
                    ? const SizedBox.shrink()
                    : SadaStatusCue(
                        icon: ended
                            ? Icons.event_busy_outlined
                            : currentRoom
                            ? Icons.headphones_outlined
                            : Icons.info_outline,
                        label: status,
                        color: currentRoom ? colors.primary : foreground,
                      ),
              ),
            ),
            if (activity != null || poll != null) ...[
              const SizedBox(height: Space.xs),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  if (activity != null) _ActivityBadge(presentation: activity),
                  if (poll != null) _ActivityBadge(presentation: poll),
                ],
              ),
            ],
            if (showTopicText) ...[
              const SizedBox(height: Space.xs),
              Text(
                topic,
                maxLines: largeText ? null : 2,
                overflow: largeText ? null : TextOverflow.ellipsis,
                style: context.text.bodyMedium?.copyWith(color: foreground),
              ),
            ],
            const SizedBox(height: Space.sm),
            LayoutBuilder(
              builder: (context, constraints) {
                if (ended) return hostLine;
                if (largeText || constraints.maxWidth < 272) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      hostLine,
                      const SizedBox(height: Space.xs),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: action,
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: hostLine),
                    const SizedBox(width: Space.sm),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.45,
                      ),
                      child: action,
                    ),
                  ],
                );
              },
            ),
            if (hostProfile != null && participants.isNotEmpty && !ended) ...[
              const SizedBox(height: Space.xs),
              Wrap(
                children: [
                  for (final speaker in participants)
                    IconButton(
                      tooltip: speaker.name ?? context.l.participant,
                      onPressed: () => hostProfile(speaker.id),
                      icon: PersonAvatar(
                        speaker.name ?? context.l.participant,
                        radius: Space.md,
                        imageUrl: speaker.avatarUrl,
                        imageOrigin: imageOrigin,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

typedef _ActivityPresentation = (String, IconData, Color, Color);

_ActivityPresentation? _activityPresentation(
  BuildContext context,
  String? code,
) {
  final content = switch (code) {
    'HOT_SEAT' => (context.l.hotSeat, Icons.local_fire_department_outlined),
    'QUIZ_ROUND' => (context.l.quiz, Icons.bolt),
    'WORD_CHALLENGE' => (context.l.wordClue, Icons.translate),
    'TWO_TRUTHS' => (context.l.twoTruths, Icons.theater_comedy_outlined),
    'FINISH_SENTENCE' => (context.l.storyChain, Icons.auto_stories_outlined),
    'POLL' => (context.l.poll, Icons.poll_outlined),
    _ => null,
  };
  if (content == null) return null;
  final tone = activityAccent(code).colors(context.colors);
  return (content.$1, content.$2, tone.container, tone.onContainer);
}

class _SpeakerAvatarStack extends StatelessWidget {
  const _SpeakerAvatarStack({
    required this.speakers,
    required this.imageOrigin,
    required this.cutoutColor,
  });

  final List<RoomSpeakerPreview> speakers;
  final Uri imageOrigin;
  final Color cutoutColor;

  @override
  Widget build(BuildContext context) {
    const speakerRadius = 13.0;
    const speakerDiameter = speakerRadius * 2;
    const step = 18.0;
    final totalWidth = speakerDiameter + step * (speakers.length - 1);

    return SizedBox(
      width: totalWidth,
      height: speakerDiameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = speakers.length - 1; i >= 0; i--)
            PositionedDirectional(
              start: i * step,
              top: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: cutoutColor, width: 2),
                ),
                child: PersonAvatar(
                  speakers[i].name ?? context.l.participant,
                  radius: speakerRadius - 2,
                  imageUrl: speakers[i].avatarUrl,
                  imageOrigin: imageOrigin,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ParticipantCountMetadata extends StatelessWidget {
  const _ParticipantCountMetadata({
    required this.count,
    required this.semanticsLabel,
  });
  final int count;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xs,
        children: [
          Icon(Icons.people_outline, size: 14, color: colors.onSurfaceVariant),
          Text(
            '$count',
            style: context.text.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicMetadata extends StatelessWidget {
  const _TopicMetadata({required this.topic});
  final String topic;

  @override
  Widget build(BuildContext context) {
    final (icon, accent) = roomTopicStyle(topic);
    final tone = accent.colors(context.colors);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Space.xs,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 14, color: tone.ink)),
        Flexible(
          child: Text(
            topic,
            style: context.text.labelMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityBadge extends StatelessWidget {
  const _ActivityBadge({required this.presentation});
  final _ActivityPresentation presentation;

  @override
  Widget build(BuildContext context) {
    final (label, icon, background, foreground) = presentation;
    return Chip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
      side: BorderSide.none,
      backgroundColor: background,
      labelStyle: context.text.labelMedium?.copyWith(color: foreground),
      avatar: Icon(icon, color: foreground, size: 16),
      label: Text(label),
    );
  }
}
