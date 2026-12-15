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
