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
    this.country,
    this.relationship,
    this.relationshipIcon,
    this.badge,
    super.key,
  });

  final String name;
  final String subtitle;
  final String? relationship, country, badge;
  final IconData? relationshipIcon;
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
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (country != null || relationship != null || badge != null)
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (country case final name?) Text(name),
                if (relationship case final label?)
                  SadaStatusCue(
                    icon: relationshipIcon ?? Icons.person_outline,
                    label: label,
                    color: context.colors.onSurfaceVariant,
                  ),
                if (badge case final label?)
                  SadaStatusCue(
                    icon: Icons.circle,
                    label: label,
                    color: SadaAccent.coral.colors(context.colors).ink,
                  ),
              ],
            ),
        ],
      ),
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
