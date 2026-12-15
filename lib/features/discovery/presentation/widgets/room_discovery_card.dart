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
    required this.currentRoom,
    required this.availabilityUnknown,
    required this.joining,
    required this.pinned,
    required this.onAction,
    required this.onTogglePin,
    required this.onHide,
    required this.onOpenProfile,
    super.key,
  });

  final ListedRoom room;
  final Uri imageOrigin;
  final bool currentRoom;
  final bool availabilityUnknown;
  final bool joining;
  final bool pinned;
  final VoidCallback onAction;
  final VoidCallback onTogglePin;
  final VoidCallback onHide;
  final ValueChanged<String> onOpenProfile;

  Future<void> _showPeople(BuildContext context) async {
    final host = room.hostId;
    final people = {
      if (host != null)
        host: RoomSpeakerPreview(host, room.host, room.hostAvatarUrl),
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
    final status = availabilityUnknown
        ? context.l.liveStatusUnknown
        : currentRoom
        ? context.l.inThisRoom
        : null;
    final largeText = SadaLayout.stacksForLargeText(context);
    final host = room.host ?? context.l.host;
    final actionLabel = currentRoom ? context.l.returnRoom : context.l.join;
    final actionName = currentRoom
        ? context.l.roomReturnNamed(room.title)
        : context.l.roomJoinNamed(room.title);

    return Card(
      margin: EdgeInsets.zero,
      color: currentRoom
          ? context.colors.primaryContainer
          : context.colors.surfaceContainerLow,
      shape: SadaShapes.large,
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
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.xs,
                        children: [
                          if (status != null)
                            Text(
                              status,
                              style: context.text.labelLarge?.copyWith(
                                color: foreground,
                              ),
                            ),
                          Text(
                            languageLabel(context, room.language),
                            style: context.text.labelLarge?.copyWith(
                              color: foreground,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        room.title,
                        style: context.text.titleLarge?.copyWith(
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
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
            if (room.topic.trim().isNotEmpty) ...[
              const SizedBox(height: Space.xs),
              Text(
                room.topic,
                maxLines: largeText ? null : 2,
                overflow: largeText ? null : TextOverflow.ellipsis,
                style: context.text.bodyMedium?.copyWith(color: foreground),
              ),
            ],
            const SizedBox(height: Space.sm),
            Row(
              children: [
                PersonAvatar(
                  host,
                  radius: 16,
                  imageUrl: room.hostAvatarUrl,
                  imageOrigin: imageOrigin,
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: Text(
                    host,
                    style: context.text.titleSmall?.copyWith(color: titleColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.xs),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.sm,
              runSpacing: Space.xs,
              children: [
                Text(
                  context.l.roomAttendance(room.count),
                  style: context.text.bodySmall?.copyWith(color: foreground),
                ),
                if (joining)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      context.l.joining,
                      semanticsLabel: context.l.roomJoiningStatus(room.title),
                    ),
                  )
                else
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: onAction,
                    child: Text(
                      actionLabel,
                      semanticsLabel: actionName,
                      textAlign: TextAlign.center,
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
