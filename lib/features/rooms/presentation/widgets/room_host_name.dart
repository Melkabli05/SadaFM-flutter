import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Keeps the host role on the name line without adding another tap target.
class RoomHostName extends StatelessWidget {
  const RoomHostName(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final ocean = SadaAccent.ocean.colors(context.colors);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: ocean.container,
        shape: SadaShapes.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xxs,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.home_rounded,
                size: 13,
                color: ocean.onContainer,
              ),
            ),
            Flexible(
              child: Text(
                name,
                semanticsLabel: '$name, ${context.l.host}',
                maxLines: SadaLayout.stacksForLargeText(context) ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.roomPersonName?.copyWith(
                  color: ocean.onContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
