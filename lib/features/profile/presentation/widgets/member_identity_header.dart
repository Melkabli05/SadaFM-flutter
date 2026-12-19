import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class MemberIdentityHeader extends StatelessWidget {
  const MemberIdentityHeader({
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.imageOrigin,
    this.actions,
    this.summary,
    this.compactPublic = false,
    super.key,
  });

  final String name;
  final String username;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final Widget? actions;
  final Widget? summary;
  final bool compactPublic;

  @override
  Widget build(BuildContext context) => Material(
    color: compactPublic
        ? Colors.transparent
        : context.colors.surfaceContainerLow,
    shape: SadaShapes.expressiveSurface,
    child: Padding(
      padding: compactPublic ? EdgeInsets.zero : const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PersonAvatar(
                name,
                radius: SadaLayout.stacksForLargeText(context) ? 26 : 36,
                imageUrl: avatarUrl,
                imageOrigin: imageOrigin,
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: context.text.profileName?.copyWith(
                        color: context.colors.onSurface,
                      ),
                    ),
                    Text(
                      '@$username',
                      textDirection: TextDirection.ltr,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (summary != null) ...[const SizedBox(height: Space.sm), summary!],
          if (actions != null) ...[const SizedBox(height: Space.md), actions!],
        ],
      ),
    ),
  );
}
