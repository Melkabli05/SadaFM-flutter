import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// A single listener summary and a swipeable strip of the available avatars.
class RoomAudienceRail extends StatelessWidget {
  const RoomAudienceRail({
    required this.count,
    required this.avatarCount,
    required this.avatarBuilder,
    required this.onViewAll,
    super.key,
  });

  final int count, avatarCount;
  final IndexedWidgetBuilder avatarBuilder;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final ocean = SadaAccent.ocean.colors(context.colors);
    return Row(
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Space.xs,
              end: Space.xs,
            ),
            child: Icon(Icons.headphones_outlined, size: 19, color: ocean.ink),
          ),
        ),
        Expanded(
          child: avatarCount == 0
              ? const SizedBox.shrink()
              : SizedBox(
                  height: Space.xxxxl,
                  child: ListView.builder(
                    key: const PageStorageKey('room-listener-avatars'),
                    primary: false,
                    scrollDirection: Axis.horizontal,
                    itemExtent: Space.xxxxl,
                    itemCount: avatarCount,
                    itemBuilder: avatarBuilder,
                  ),
                ),
        ),
        const SizedBox(width: Space.xs),
        Tooltip(
          message: context.l.viewAllListeners,
          child: TextButton(
            key: const ValueKey('room-listener-count'),
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              minimumSize: const Size(Space.xxxxl, Space.xxxxl),
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              shape: SadaShapes.pill,
            ).copyWith(shape: SadaShapes.press(context, rest: SadaShapes.pill)),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: ocean.container,
                shape: SadaShapes.pill,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.sm,
                  vertical: Space.xxs,
                ),
                child: Text(
                  '$count',
                  semanticsLabel: '${context.l.listeners}: $count',
                  style: context.text.labelLarge?.copyWith(
                    color: ocean.onContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RoomAudienceAvatar extends StatelessWidget {
  const RoomAudienceAvatar({
    required this.name,
    this.imageUrl,
    this.imageOrigin,
    this.onPressed,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final Uri? imageOrigin;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final avatar = ExcludeSemantics(
      child: PersonAvatar(
        name,
        radius: 13,
        imageUrl: imageUrl,
        imageOrigin: imageOrigin,
      ),
    );
    if (onPressed == null) {
      return Semantics(
        label: name,
        child: Center(child: avatar),
      );
    }
    return IconButton(
      tooltip: name,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(
        width: Space.xxxxl,
        height: Space.xxxxl,
      ),
      onPressed: onPressed,
      icon: avatar,
    );
  }
}
