import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';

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
    final summary = RoomAudienceAction(count: count, onPressed: onViewAll);
    if (avatarCount == 0) {
      return Align(alignment: AlignmentDirectional.centerStart, child: summary);
    }
    final remaining = count - avatarCount;
    final avatars = SizedBox(
      height: Space.xxxxl,
      child: ListView.builder(
        key: const PageStorageKey('room-listener-avatars'),
        primary: false,
        scrollDirection: Axis.horizontal,
        itemExtent: Space.xxxxl,
        itemCount: avatarCount + (remaining > 0 ? 1 : 0),
        itemBuilder: (context, index) => index < avatarCount
            ? avatarBuilder(context, index)
            : TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: Text('+$remaining', maxLines: 1),
              ),
      ),
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        if (bounds.maxWidth < 230 || SadaLayout.stacksForLargeText(context)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [summary, avatars],
          );
        }
        return Row(
          children: [
            summary,
            Expanded(child: avatars),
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
