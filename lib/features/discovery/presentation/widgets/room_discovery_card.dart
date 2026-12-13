import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomDiscoveryCard extends StatelessWidget {
  const RoomDiscoveryCard({
    required this.room,
    required this.imageOrigin,
    required this.isActive,
    required this.onTap,
    super.key,
  });

  final ListedRoom room;
  final Uri imageOrigin;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.large,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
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
                Flexible(
                  child: Text(
                    languageLabel(context, room.language),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelMedium,
                  ),
                ),
                const Spacer(),
                _RoomAttendance(count: room.count),
              ],
            ),
            const SizedBox(height: Space.sm),
            Text(
              room.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleLarge,
            ),
            if (room.topic.trim().isNotEmpty) ...[
              const SizedBox(height: Space.xs),
              Text(
                room.topic,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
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
                        PersonAvatar(
                          room.host ?? context.l.host,
                          radius: 20,
                          imageUrl: room.hostAvatarUrl,
                          imageOrigin: imageOrigin,
                        ),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Text(
                            room.host ?? context.l.host,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.sm),
                    Row(
                      children: [
                        for (final speaker in speakers)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              end: Space.xs,
                            ),
                            child: Semantics(
                              label: speaker.name ?? context.l.participant,
                              child: PersonAvatar(
                                speaker.name ?? context.l.participant,
                                radius: 14,
                                imageUrl: speaker.avatarUrl,
                                imageOrigin: imageOrigin,
                              ),
                            ),
                          ),
                        if (availableSpeakers.length > speakers.length)
                          Text(
                            '+${availableSpeakers.length - speakers.length}',
                            style: context.text.labelSmall,
                          ),
                        const Spacer(),
                        Icon(
                          isActive ? Icons.replay : Icons.arrow_forward,
                          size: 20,
                          color: context.colors.primary,
                        ),
                        const SizedBox(width: Space.xs),
                        Flexible(
                          child: Text(
                            isActive ? context.l.returnRoom : context.l.join,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.labelLarge?.copyWith(
                              color: context.colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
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
