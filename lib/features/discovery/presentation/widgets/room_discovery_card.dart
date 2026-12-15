import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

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
    required this.onTogglePin,
    required this.onHide,
    required this.onOpenProfile,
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
  final VoidCallback onTogglePin;
  final VoidCallback onHide;
  final ValueChanged<String> onOpenProfile;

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
    if (context.mounted && selected != null) onOpenProfile(selected);
  }

  @override
  Widget build(BuildContext context) {
    final foreground = currentRoom
        ? context.colors.onPrimaryContainer
        : context.colors.onSurfaceVariant;
    final titleColor = currentRoom
        ? context.colors.onPrimaryContainer
        : context.colors.onSurface;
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
    final hostLine = Row(
      children: [
        PersonAvatar(
          host,
          radius: Space.md,
          imageUrl: room.hostAvatarUrl,
          imageOrigin: imageOrigin,
        ),
        const SizedBox(width: Space.xs),
        Expanded(
          child: Text(
            room.host == null ? host : context.l.roomHostedBy(host),
            style: context.text.bodyMedium?.copyWith(color: titleColor),
          ),
        ),
      ],
    );
    final action = FilledButton.tonal(
      style: FilledButton.styleFrom(
        minimumSize: const Size.square(Space.xxxxl),
      ),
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
      color: currentRoom
          ? context.colors.primaryContainer
          : context.colors.surfaceContainerLow,
      shape: SadaShapes.expressiveSurface,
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
                          Text(
                            context.l.roomAttendance(room.count),
                            style: context.text.bodySmall?.copyWith(
                              color: foreground,
                            ),
                          ),
                          if (followedHost || recommended)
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
                const SizedBox(width: Space.xs),
                PopupMenuButton<_RoomMenuAction>(
                  tooltip: context.l.roomOptions,
                  onSelected: (action) {
                    switch (action) {
                      case _RoomMenuAction.people:
                        _showPeople(context);
                      case _RoomMenuAction.pin:
                        onTogglePin();
                      case _RoomMenuAction.hide:
                        onHide();
                    }
                  },
                  itemBuilder: (context) => [
                    if (room.hostId != null || room.speakerProfiles.isNotEmpty)
                      PopupMenuItem(
                        value: _RoomMenuAction.people,
                        child: Text(context.l.roomKnownPeople),
                      ),
                    PopupMenuItem(
                      value: _RoomMenuAction.pin,
                      child: Text(
                        pinned ? context.l.unpinRoom : context.l.pinRoom,
                      ),
                    ),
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
              Text(
                status,
                style: context.text.labelLarge?.copyWith(color: foreground),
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
  final scheme = context.colors;
  return switch (code) {
    'HOT_SEAT' => (
      context.l.hotSeat,
      Icons.local_fire_department_outlined,
      scheme.secondaryContainer,
      scheme.onSecondaryContainer,
    ),
    'QUIZ_ROUND' => (
      context.l.quiz,
      Icons.bolt,
      scheme.tertiaryContainer,
      scheme.onTertiaryContainer,
    ),
    'WORD_CHALLENGE' => (
      context.l.wordClue,
      Icons.translate,
      scheme.primaryContainer,
      scheme.onPrimaryContainer,
    ),
    'TWO_TRUTHS' => (
      context.l.twoTruths,
      Icons.theater_comedy_outlined,
      scheme.secondaryContainer,
      scheme.onSecondaryContainer,
    ),
    'FINISH_SENTENCE' => (
      context.l.storyChain,
      Icons.auto_stories_outlined,
      scheme.tertiaryContainer,
      scheme.onTertiaryContainer,
    ),
    'POLL' => (
      context.l.poll,
      Icons.poll_outlined,
      scheme.secondaryContainer,
      scheme.onSecondaryContainer,
    ),
    _ => null,
  };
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
