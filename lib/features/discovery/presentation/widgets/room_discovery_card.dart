import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomDiscoveryCard extends StatelessWidget {
  const RoomDiscoveryCard({
    required this.room,
    required this.imageOrigin,
    required this.onOpenRoom,
    required this.onOpenProfile,
    super.key,
  });

  final ListedRoom room;
  final Uri imageOrigin;
  final VoidCallback onOpenRoom;
  final ValueChanged<String> onOpenProfile;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.large,
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.graphic_eq, size: 18, color: context.colors.primary),
              const SizedBox(width: Space.xs),
              Text(
                context.l.live,
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.primary,
                ),
              ),
              const SizedBox(width: Space.sm),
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
              const SizedBox(width: Space.xs),
              _RoomAttendance(count: room.count),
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
              final previewLimit = constraints.maxWidth < 360 ? 1 : 3;
              final speakers = availableSpeakers.take(previewLimit).toList();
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
                            count: availableSpeakers.length - speakers.length,
                          ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: Space.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.tonalIcon(
              onPressed: onOpenRoom,
              icon: const Icon(Icons.arrow_forward),
              label: Text(context.l.viewRoom),
            ),
          ),
        ],
      ),
    ),
  );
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

class _RoomAttendance extends StatelessWidget {
  const _RoomAttendance({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l.roomAttendance(count),
    child: ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: ShapeDecoration(
          color: context.colors.surfaceContainerHigh,
          shape: SadaShapes.pill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.headphones,
              size: 16,
              color: context.colors.onSurfaceVariant,
            ),
            const SizedBox(width: Space.xs),
            Text(
              '$count',
              style: context.text.labelLarge?.copyWith(
                color: context.colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
