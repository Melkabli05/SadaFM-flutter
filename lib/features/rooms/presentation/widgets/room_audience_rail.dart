import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// A fixed listener preview; the count opens the complete roster.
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
    final scale = MediaQuery.textScalerOf(context);
    final itemWidth = scale.scale(48).clamp(48.0, 78.0);
    final itemHeight = 36 + scale.scale(14);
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
                  height: itemHeight,
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final visible = (bounds.maxWidth / itemWidth)
                          .floor()
                          .clamp(0, avatarCount);
                      return Row(
                        key: const ValueKey('room-listener-avatars'),
                        children: [
                          for (var index = 0; index < visible; index++)
                            SizedBox(
                              width: itemWidth,
                              child: avatarBuilder(context, index),
                            ),
                        ],
                      );
                    },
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
    final tile = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      spacing: Space.xxs,
      children: [
        ExcludeSemantics(
          child: PersonAvatar(
            name,
            radius: 16,
            imageUrl: imageUrl,
            imageOrigin: imageOrigin,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xxs),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelSmall?.copyWith(
              height: 1,
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
    return Tooltip(
      message: name,
      excludeFromSemantics: true,
      child: onPressed == null
          ? tile
          : TextButton(
              onPressed: onPressed,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(Space.xxxxl, Space.xxxxl),
                shape: SadaShapes.large,
              ),
              child: tile,
            ),
    );
  }
}
