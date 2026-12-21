import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/data/room_topic_options.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomContextHeader extends StatelessWidget {
  const RoomContextHeader({required this.room, super.key});

  final ListedRoom room;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: Space.lg,
        runSpacing: Space.xs,
        children: [
          _RoomContextItem(
            icon: Icons.translate,
            label: languageLabel(context, room.language),
          ),
          _RoomContextItem(
            icon: Icons.headphones_outlined,
            label: context.l.roomAttendance(room.count),
          ),
        ],
      ),
      if (room.topic.isNotEmpty) ...[
        const SizedBox(height: Space.sm),
        Text(room.topic, style: context.text.bodyMedium),
      ],
    ],
  );
}

/// The room identity shares one compact title stack with its session metadata.
class RoomHeaderTitle extends StatelessWidget {
  const RoomHeaderTitle({
    required this.title,
    required this.language,
    required this.count,
    this.status,
    this.connectionAnnouncement,
    this.demo = false,
    super.key,
  });

  final String title;
  final String language;
  final int count;
  final Widget? status;
  final String? connectionAnnouncement;
  final bool demo;

  static double toolbarHeight(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return (scaler.scale(22) * 1.25 + scaler.scale(12) * 1.4 + Space.sm)
        .clamp(56.0, double.infinity)
        .toDouble();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        container: true,
        label: connectionAnnouncement ?? title,
        liveRegion: connectionAnnouncement != null,
        excludeSemantics: true,
        child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      status ??
          Text.rich(
            TextSpan(
              children: [
                if (demo)
                  TextSpan(
                    text: '${context.l.demoPreview} · ',
                    semanticsLabel: '${context.l.demo}. ',
                  ),
                TextSpan(text: languageLabel(context, language)),
                const TextSpan(text: ' · '),
                TextSpan(text: context.l.roomAttendance(count)),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
    ],
  );
}

class _RoomContextItem extends StatelessWidget {
  const _RoomContextItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
          const SizedBox(width: Space.xs),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: context.text.labelLarge?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

String? distinctRoomTopic(String? value) {
  final topic = value?.trim();
  return topic == null ||
          topic.isEmpty ||
          topic.toLowerCase() == defaultRoomTopic.toLowerCase()
      ? null
      : topic;
}

// Keep a meaningful topic separate from language and attendance.
class RoomTopicCue extends StatelessWidget {
  const RoomTopicCue(this.topic, {super.key});

  final String topic;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: context.colors.surfaceContainer,
        shape: SadaShapes.large,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        child: Text(
          topic,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.labelLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}

/// The count itself is the affordance; there is no second audience heading.
class RoomAudienceAction extends StatelessWidget {
  const RoomAudienceAction({
    required this.count,
    required this.onPressed,
    super.key,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: context.l.viewAllListeners,
    child: TextButton.icon(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, Space.xxxxl),
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.headphones_outlined, size: 18),
      label: Text('${context.l.listeners} · $count'),
    ),
  );
}
