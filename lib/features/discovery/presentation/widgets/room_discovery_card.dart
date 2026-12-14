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
    required this.onRetry,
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
  final VoidCallback onRetry;
  final VoidCallback onTogglePin;
  final VoidCallback onHide;
  final ValueChanged<String> onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final statusColor = availabilityUnknown
        ? context.colors.onSurfaceVariant
        : context.colors.primary;
    final statusLabel = availabilityUnknown
        ? context.l.liveStatusUnknown
        : currentRoom
        ? context.l.inThisRoom
        : context.l.live;
    final actionButton = joining
        ? FilledButton.tonalIcon(
            onPressed: null,
            icon: const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            label: Text(context.l.joining),
          )
        : availabilityUnknown
        ? OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(context.l.tryAgain),
          )
        : currentRoom
        ? FilledButton.tonalIcon(
            onPressed: onAction,
            icon: const Icon(Icons.arrow_forward),
            label: Text(context.l.returnRoom),
          )
        : FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.headphones),
            label: Text(context.l.join),
          );

    return Semantics(
      container: true,
      label: room.title,
      child: Card(
        margin: EdgeInsets.zero,
        color: currentRoom
            ? context.colors.surfaceContainerHigh
            : context.colors.surfaceContainerLow,
        shape: SadaShapes.large,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Semantics(
                          label: statusLabel,
                          child: ExcludeSemantics(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 152),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    availabilityUnknown
                                        ? Icons.wifi_off
                                        : currentRoom
                                        ? Icons.headphones
                                        : Icons.graphic_eq,
                                    size: 18,
                                    color: statusColor,
                                  ),
                                  const SizedBox(width: Space.xs),
                                  Flexible(
                                    child: Text(
                                      statusLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.text.labelLarge?.copyWith(
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.translate,
                                size: 16,
                                color: context.colors.onSurfaceVariant,
                              ),
                              const SizedBox(width: Space.xs),
                              Flexible(
                                child: Text(
                                  languageLabel(context, room.language),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.labelMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<_RoomMenuAction>(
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
              const SizedBox(height: Space.sm),
              Text(room.title, style: context.text.titleLarge),
              if (room.topic.trim().isNotEmpty) ...[
                const SizedBox(height: Space.xs),
                Text(
                  room.topic,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: Space.sm),
              LayoutBuilder(
                builder: (context, constraints) {
                  final availableSpeakers = room.speakerProfiles
                      .where((speaker) => speaker.id != room.hostId)
                      .toList();
                  final previewLimit =
                      constraints.maxWidth < SadaBreakpoints.extraCompact
                      ? 1
                      : 3;
                  final speakers = availableSpeakers
                      .take(previewLimit)
                      .toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          _RoomProfileButton(
                            name: room.host ?? context.l.host,
                            imageUrl: room.hostAvatarUrl,
                            imageOrigin: imageOrigin,
                            onPressed: room.hostId == null
                                ? null
                                : () => onOpenProfile(room.hostId!),
                          ),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  room.host ?? context.l.host,
                                  style: context.text.titleSmall,
                                ),
                                if (room.host != null)
                                  Text(
                                    context.l.host,
                                    style: context.text.bodySmall?.copyWith(
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (speakers.isNotEmpty ||
                          availableSpeakers.length > speakers.length) ...[
                        const SizedBox(height: Space.xs),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: Space.xs,
                          children: [
                            for (final speaker in speakers)
                              _RoomProfileButton(
                                name: speaker.name ?? context.l.participant,
                                imageUrl: speaker.avatarUrl,
                                imageOrigin: imageOrigin,
                                onPressed: () => onOpenProfile(speaker.id),
                              ),
                            if (availableSpeakers.length > speakers.length)
                              _MoreSpeakers(
                                count:
                                    availableSpeakers.length - speakers.length,
                              ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: Space.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final attendance = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.group_outlined,
                        size: 18,
                        color: context.colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: Space.xs),
                      Flexible(
                        child: Text(
                          context.l.roomAttendance(room.count),
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  );
                  final compact =
                      constraints.maxWidth < SadaBreakpoints.extraCompact ||
                      SadaLayout.stacksForLargeText(context);
                  if (compact) {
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
                          child: actionButton,
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: attendance),
                      actionButton,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomProfileButton extends StatelessWidget {
  const _RoomProfileButton({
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
  Widget build(BuildContext context) {
    final avatar = PersonAvatar(
      name,
      radius: 18,
      imageUrl: imageUrl,
      imageOrigin: imageOrigin,
    );

    if (onPressed == null) return avatar;

    return IconButton(
      tooltip: '${context.l.profile}: $name',
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      icon: ExcludeSemantics(child: avatar),
    );
  }
}

class _MoreSpeakers extends StatelessWidget {
  const _MoreSpeakers({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: ShapeDecoration(
      color: context.colors.surfaceContainerHigh,
      shape: SadaShapes.pill,
    ),
    alignment: Alignment.center,
    child: Text('+$count', style: context.text.labelLarge),
  );
}
