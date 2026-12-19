import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The directory identity and its separate action slot, without account state.
class PeopleIdentityRow extends StatelessWidget {
  const PeopleIdentityRow({
    required this.name,
    required this.subtitle,
    required this.onOpenProfile,
    this.avatarUrl,
    this.imageOrigin,
    this.actions,
    super.key,
  });

  final String name;
  final String subtitle;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final VoidCallback onOpenProfile;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final identity = ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: Space.xxxxl,
      horizontalTitleGap: Space.sm,
      leading: PersonAvatar(
        name,
        radius: 22,
        imageUrl: avatarUrl,
        imageOrigin: imageOrigin,
      ),
      title: Text(
        name,
        style: context.text.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: onOpenProfile,
    );
    final rowActions = actions;
    if (rowActions == null) return identity;
    return LayoutBuilder(
      builder: (context, bounds) {
        if (bounds.maxWidth < 328 || SadaLayout.stacksForLargeText(context)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              identity,
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: rowActions,
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: identity),
            rowActions,
          ],
        );
      },
    );
  }
}
