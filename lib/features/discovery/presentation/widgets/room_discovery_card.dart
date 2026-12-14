import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

enum _RoomMenuAction { pin, hide }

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

  @override
  Widget build(BuildContext context) {
    final background = currentRoom
        ? context.colors.primaryContainer
        : context.colors.surfaceContainerLow;
    final foreground = currentRoom
        ? context.colors.onPrimaryContainer
        : context.colors.onSurfaceVariant;
    final status = availabilityUnknown
        ? context.l.liveStatusUnknown
        : currentRoom
        ? context.l.inThisRoom
        : null;
    final statusColor = availabilityUnknown
        ? context.colors.onSurfaceVariant
        : currentRoom
        ? context.colors.onPrimaryContainer
        : context.colors.primary;
    final knownSpeakers = <RoomSpeakerPreview>[
      for (final speaker in room.speakerProfiles)
        if (speaker.id != room.hostId) speaker,
    ].take(3).toList();

    return Card(
      margin: EdgeInsets.zero,
      color: background,
      shape: SadaShapes.large,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          InkWell(
            onTap: joining ? null : onAction,
            customBorder: SadaShapes.large,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 48),
                    child: Wrap(
                      spacing: Space.sm,
                      runSpacing: Space.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (status != null)
                          _RoomStatus(
                            label: status,
                            color: statusColor,
                            unknown: availabilityUnknown,
                          ),
                        Text(
                          languageLabel(context, room.language),
                          style: context.text.labelLarge?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    room.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleLarge?.copyWith(
                      color: currentRoom
                          ? context.colors.onPrimaryContainer
                          : context.colors.onSurface,
                    ),
                  ),
                  if (room.topic.trim().isNotEmpty) ...[
                    const SizedBox(height: Space.xs),
                    Text(
                      room.topic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.sm),
                  Row(
                    children: [
                      _ProfileAction(
                        name: room.host ?? context.l.host,
                        imageUrl: room.hostAvatarUrl,
                        imageOrigin: imageOrigin,
                        onPressed: room.hostId == null
                            ? null
                            : () => onOpenProfile(room.hostId!),
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(
                        child: Text(
                          room.host ?? context.l.host,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall?.copyWith(
                            color: currentRoom
                                ? context.colors.onPrimaryContainer
                                : context.colors.onSurface,
                          ),
                        ),
                      ),
                      for (final speaker in knownSpeakers)
                        _ProfileAction(
                          name: speaker.name ?? context.l.participant,
                          imageUrl: speaker.avatarUrl,
                          imageOrigin: imageOrigin,
                          onPressed: () => onOpenProfile(speaker.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.xs),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final attendance = Row(
                        children: [
                          Icon(
                            Icons.group_outlined,
                            size: 18,
                            color: foreground,
                          ),
                          const SizedBox(width: Space.xs),
                          Flexible(
                            child: Text(
                              context.l.roomAttendance(room.count),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodySmall?.copyWith(
                                color: foreground,
                              ),
                            ),
                          ),
                        ],
                      );
                      final action = joining
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Wrap(
                              alignment: WrapAlignment.end,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: Space.xs,
                              children: [
                                Text(
                                  currentRoom
                                      ? context.l.returnRoom
                                      : context.l.join,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.labelLarge?.copyWith(
                                    color: currentRoom
                                        ? context.colors.onPrimaryContainer
                                        : context.colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward,
                                  size: 18,
                                  color: currentRoom
                                      ? context.colors.onPrimaryContainer
                                      : context.colors.primary,
                                ),
                              ],
                            );
                      final stacked =
                          constraints.maxWidth < 250 ||
                          SadaLayout.stacksForLargeText(context);
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: attendance,
                            ),
                            const SizedBox(height: Space.xs),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth,
                                ),
                                child: action,
                              ),
                            ),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: attendance),
                          const SizedBox(width: Space.xs),
                          Flexible(child: action),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: PopupMenuButton<_RoomMenuAction>(
              tooltip: context.l.roomOptions,
              onSelected: (action) {
                switch (action) {
                  case _RoomMenuAction.pin:
                    onTogglePin();
                  case _RoomMenuAction.hide:
                    onHide();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _RoomMenuAction.pin,
                  child: Text(pinned ? context.l.unpinRoom : context.l.pinRoom),
                ),
                PopupMenuItem(
                  value: _RoomMenuAction.hide,
                  child: Text(context.l.notInterested),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomStatus extends StatelessWidget {
  const _RoomStatus({
    required this.label,
    required this.color,
    required this.unknown,
  });

  final String label;
  final Color color;
  final bool unknown;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(unknown ? Icons.wifi_off : Icons.graphic_eq, size: 16, color: color),
      const SizedBox(width: Space.xs),
      Text(label, style: context.text.labelLarge?.copyWith(color: color)),
    ],
  );
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.name,
    required this.imageUrl,
    required this.imageOrigin,
    required this.onPressed,
  });

  final String name;
  final String? imageUrl;
  final Uri imageOrigin;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: '${context.l.profile}: $name',
    onPressed: onPressed,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    icon: ExcludeSemantics(
      child: PersonAvatar(
        name,
        radius: 16,
        imageUrl: imageUrl,
        imageOrigin: imageOrigin,
      ),
    ),
  );
}
