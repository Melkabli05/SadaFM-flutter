import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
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
    super.key,
  });

  final String title;
  final String language;
  final int count;
  final Widget? status;
  final String? connectionAnnouncement;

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
