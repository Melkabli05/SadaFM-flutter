import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/data/room_topic_options.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';

enum _RoomMenuAction { people, pin, hide }

class RoomDiscoveryCard extends StatelessWidget {
  const RoomDiscoveryCard({
    required this.room,
    required this.imageOrigin,
    this.nowMillis = 0,
    this.recommended = false,
    this.followedHost = false,
    required this.currentRoom,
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

  final ListedRoom room;
  final Uri imageOrigin;
  final int nowMillis;
  final bool recommended;
  final bool followedHost;
  final bool currentRoom;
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
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ListView(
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
                  style: sheetContext.text.titleLarge,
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
    final showTopicPill =
        topic.isNotEmpty && topic != room.title.trim() && isPresetRoomTopic(topic);
    final showTopicText =
        topic.isNotEmpty && topic != room.title.trim() && !showTopicPill;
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
              else if (speakerAvatars.isNotEmpty && !ended)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: Space.sm),
                  child: _SpeakerAvatarStack(
                    host: host,
                    hostAvatarUrl: room.hostAvatarUrl,
                    speakers: speakerAvatars,
                    imageOrigin: imageOrigin,
                    cutoutColor: currentRoom
                        ? colors.surfaceContainerLowest
                        : ended
                        ? colors.surfaceContainerLow
                        : colors.surfaceContainer,
                  ),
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
            ],
          );
    final action = currentRoom
        ? FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              shape: SadaShapes.pill,
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
            ),
            onPressed: canTapCard ? onAction : null,
            child: Semantics(
              liveRegion: joining,
              child: Text(
                joining ? context.l.joining : actionLabel,
                semanticsLabel: joining
                    ? context.l.roomJoiningStatus(room.title)
                    : actionName,
                textAlign: TextAlign.center,
              ),
            ),
          )
        : FilledButton.tonal(
            style: context.tonalActionStyle.copyWith(
              minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
              shape: const WidgetStatePropertyAll(SadaShapes.pill),
            ),
            onPressed: canTapCard ? onAction : null,
            child: Semantics(
              liveRegion: joining,
              child: Text(
                joining ? context.l.joining : actionLabel,
                semanticsLabel: joining
                    ? context.l.roomJoiningStatus(room.title)
                    : actionName,
                textAlign: TextAlign.center,
              ),
            ),
          );

    // M3 Expressive containment: distinct tonal shell for active room vs. live
    // room vs. ended room, plus subtle border signifier for click certainty.
    final cardColor = currentRoom
        ? colors.surfaceContainerLowest
        : ended
        ? colors.surfaceContainerLow
        : colors.surfaceContainer;
    final cardShape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(24)),
      side: currentRoom
          ? BorderSide(color: colors.primary, width: 1.5)
          : BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.35),
              width: 1,
            ),
    );

    final flagCode = languageFlagCountryCodeFor(room.language);
    final languagePill = DecoratedBox(
      decoration: ShapeDecoration(
        color: ocean.container,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          side: BorderSide(
            color: currentRoom
                ? ocean.ink
                : ocean.ink.withValues(alpha: 0.2),
            width: currentRoom ? 1.25 : 1,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xxs + 1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xs,
          children: [
            if (flagCode == null)
              Icon(Icons.language_rounded, size: 14, color: ocean.ink)
            else
              Flag.fromString(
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
            Text(
              languageLabel(context, room.language),
              style: context.text.labelMedium?.copyWith(
                color: ocean.onContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );

    return Card(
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
                          maxLines: largeText ? null : 1,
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
                          languagePill,
                          if (showTopicPill) _TopicPill(topic: topic),
                          if (!ended && !availabilityUnknown)
                            _ParticipantCountPill(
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
                  PopupMenuButton<_RoomMenuAction>(
                    tooltip: context.l.roomOptions,
                    onSelected: (action) {
                      switch (action) {
                        case _RoomMenuAction.people:
                          _showPeople(context);
                        case _RoomMenuAction.pin:
                          onTogglePin?.call();
                        case _RoomMenuAction.hide:
                          onHide?.call();
                      }
                    },
                    itemBuilder: (context) => [
                      if (canShowPeople)
                        PopupMenuItem(
                          value: _RoomMenuAction.people,
                          child: Text(context.l.roomKnownPeople),
                        ),
                      if (onTogglePin != null)
                        PopupMenuItem(
                          value: _RoomMenuAction.pin,
                          child: Text(
                            pinned ? context.l.unpinRoom : context.l.pinRoom,
                          ),
                        ),
                      if (onHide != null)
                        PopupMenuItem(
                          value: _RoomMenuAction.hide,
                          child: Text(context.l.notInterested),
                        ),
                    ],
                  ),
              ],
            ),
            if (status != null) ...[
              const SizedBox(height: Space.xs),
              SadaStatusCue(
                icon: ended
                    ? Icons.event_busy_outlined
                    : currentRoom
                    ? Icons.headphones_outlined
                    : Icons.info_outline,
                label: status,
                color: currentRoom ? colors.primary : foreground,
              ),
            ],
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
    required this.host,
    required this.hostAvatarUrl,
    required this.speakers,
    required this.imageOrigin,
    required this.cutoutColor,
  });

  final String host;
  final String? hostAvatarUrl;
  final List<RoomSpeakerPreview> speakers;
  final Uri imageOrigin;
  final Color cutoutColor;

  @override
  Widget build(BuildContext context) {
    const hostRadius = 16.0;
    const speakerRadius = 13.0;
    const hostDiameter = hostRadius * 2;
    const speakerDiameter = speakerRadius * 2;
    const step = 18.0;
    final totalWidth = hostDiameter + step * speakers.length;

    return SizedBox(
      width: totalWidth,
      height: hostDiameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = speakers.length - 1; i >= 0; i--)
            PositionedDirectional(
              start: hostDiameter - 8 + i * step,
              top: (hostDiameter - speakerDiameter) / 2,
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
          PositionedDirectional(
            start: 0,
            top: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: cutoutColor, width: 2),
              ),
              child: PersonAvatar(
                host,
                radius: hostRadius - 2,
                imageUrl: hostAvatarUrl,
                imageOrigin: imageOrigin,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantCountPill extends StatelessWidget {
  const _ParticipantCountPill({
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
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.surfaceContainerHighest,
          shape: SadaShapes.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.xxs + 1,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.xs,
            children: [
              Icon(
                Icons.people_outline,
                size: 14,
                color: colors.onSurfaceVariant,
              ),
              Text(
                '$count',
                style: context.text.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicPill extends StatelessWidget {
  const _TopicPill({required this.topic});
  final String topic;

  @override
  Widget build(BuildContext context) {
    final (icon, accent) = roomTopicStyle(topic);
    final tone = accent.colors(context.colors);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tone.container,
        shape: SadaShapes.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xxs + 1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xs,
          children: [
            Icon(icon, size: 14, color: tone.ink),
            Flexible(
              child: Text(
                topic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium?.copyWith(
                  color: tone.onContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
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
