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
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 56),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.xs,
      ),
      visualDensity: VisualDensity.standard,
    ),
    onPressed: onPressed,
    child: Row(
      spacing: Space.sm,
      children: [
        ExcludeSemantics(
          child: Icon(expanded ? Icons.expand_less : Icons.groups_outlined),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                expanded
                    ? context.l.roomShowFewerSpeakers
                    : '${context.l.roomSeeAllSpeakers} · +${MaterialLocalizations.of(context).formatDecimal(hiddenCount)}',
              ),
              if (activeName case final name? when !expanded)
                Text(
                  '$name · ${context.l.speaking}',
                  key: const ValueKey('room-hidden-active-speaker'),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: context.text.bodySmall,
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
