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
    super.key,
  });

  final String name;
  final String username;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final Widget? actions;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.expressiveSurface,
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonAvatar(
                name,
                radius: SadaLayout.stacksForLargeText(context) ? 24 : 30,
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
          if (actions != null) ...[const SizedBox(height: Space.md), actions!],
        ],
      ),
    ),
  );
}
