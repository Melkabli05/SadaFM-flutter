import 'package:intl/intl.dart';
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
    final itemHeight = 34 + scale.scale(14);
    return LayoutBuilder(
      builder: (context, bounds) {
        const leading = 24.0;
        final countWidth = scale.scale(56).clamp(56.0, 84.0);
        final visible = ((bounds.maxWidth - leading - countWidth) / itemWidth)
            .floor()
            .clamp(0, avatarCount);
        final hidden = count - visible;
        return Row(
          children: [
            SizedBox(
              width: leading,
              child: ExcludeSemantics(
                child: Icon(
                  Icons.headphones_outlined,
                  size: 18,
                  color: ocean.ink,
                ),
              ),
            ),
            Expanded(
              child: SizedBox(
                height: itemHeight,
                child: Row(
                  key: const ValueKey('room-listener-avatars'),
                  children: [
                    for (var index = 0; index < visible; index++)
                      SizedBox(
                        width: itemWidth,
                        child: avatarBuilder(context, index),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: countWidth,
              child: Tooltip(
                message: context.l.viewAllListeners,
                child: TextButton(
                  key: const ValueKey('room-listener-count'),
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(Space.xxxxl, Space.xxxxl),
                    padding: EdgeInsets.zero,
                  ).copyWith(shape: SadaShapes.press(context)),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: ocean.container,
                      shape: SadaShapes.pill,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.xs,
                        vertical: Space.xxs,
                      ),
                      child: Text(
                        hidden > 0 && visible > 0
                            ? '+${NumberFormat.compact(locale: context.l.localeName).format(hidden)}'
                            : NumberFormat.compact(locale: context.l.localeName)
                                  .format(count),
                        semanticsLabel: '${context.l.listeners}: $count',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelMedium?.copyWith(
                          color: ocean.onContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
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
            radius: 15,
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
