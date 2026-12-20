import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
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
    final foreground = context.colors.onSurfaceVariant;
    final titleColor = context.colors.onSurface;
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
    final canShowPeople =
        onOpenProfile != null &&
        (room.hostId != null || room.speakerProfiles.isNotEmpty);
    final attendance = context.l.roomAttendance(room.count);
    final avatar = PersonAvatar(
      host,
      radius: Space.md,
      imageUrl: room.hostAvatarUrl,
      imageOrigin: imageOrigin,
    );
    final hostId = room.hostId;
    final hostProfile = onOpenProfile;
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
                const SizedBox(width: Space.xs),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      availabilityUnknown ? context.l.roomHostedBy(host) : host,
                      style: context.text.titleSmall?.copyWith(
                        color: titleColor,
                      ),
                    ),
                    Text(
                      availabilityUnknown || ended
                          ? attendance
                          : room.count == 1
                          ? context.l.host
                          : '${context.l.host} · $attendance',
                      semanticsLabel:
                          !availabilityUnknown && !ended && room.count == 1
                          ? '${context.l.host} · $attendance'
                          : null,
                      style: context.text.bodySmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
    final participants = {
      for (final speaker in room.speakerProfiles)
        if (speaker.id != hostId) speaker.id: speaker,
    }.values.take(5);
    final action = FilledButton.tonal(
      style: context.tonalActionStyle,
      onPressed: joining || ended || joinBlocked ? null : onAction,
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

    return Card(
      margin: EdgeInsets.zero,
      color: context.colors.surfaceContainer,
      shape: SadaShapes.surface,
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
                          style: context.text.roomTitle?.copyWith(
                            color: titleColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            languageLabel(context, room.language),
                            style: context.text.labelLarge?.copyWith(
                              color: foreground,
                            ),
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
                              style: context.text.bodySmall?.copyWith(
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
                color: currentRoom ? context.colors.primary : foreground,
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
            if (topic.isNotEmpty && topic != room.title.trim()) ...[
              const SizedBox(height: Space.xs),
              Text(
                topic,
                maxLines: largeText ? null : 2,
                overflow: largeText ? null : TextOverflow.ellipsis,
                style: context.text.bodyMedium?.copyWith(color: foreground),
              ),
            ],
            const SizedBox(height: Space.xs),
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
            if (hostProfile != null && participants.isNotEmpty && !ended)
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
