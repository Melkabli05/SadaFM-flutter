import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class RoomStageOverflow extends StatelessWidget {
  const RoomStageOverflow({
    required this.hiddenCount,
    required this.onPressed,
    this.expanded = false,
    this.activeName,
    super.key,
  });

  final int hiddenCount;
  final bool expanded;
  final String? activeName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    onPressed: onPressed,
    child: Row(
      children: [
        Icon(expanded ? Icons.expand_less : Icons.groups_outlined),
        const SizedBox(width: Space.xs),
        Expanded(
          child: Text(
            expanded
                ? context.l.roomShowFewerSpeakers
                : '${context.l.roomSeeAllSpeakers} · +${MaterialLocalizations.of(context).formatDecimal(hiddenCount)}',
          ),
        ),
        if (activeName case final name? when !expanded) ...[
          const SizedBox(width: Space.xs),
          Flexible(
            child: Text(
              '$name · ${context.l.speaking}',
              key: const ValueKey('room-hidden-active-speaker'),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: context.text.labelSmall,
            ),
          ),
        ],
      ],
    ),
  );
}
