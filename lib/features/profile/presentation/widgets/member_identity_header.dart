import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class MemberIdentityHeader extends StatelessWidget {
  const MemberIdentityHeader({
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.imageOrigin,
    this.bio,
    this.actions,
    super.key,
  });

  final String name;
  final String username;
  final String? bio;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final Widget? actions;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.primaryContainer,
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
                radius: 36,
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
                      style: context.text.headlineSmall?.copyWith(
                        color: context.colors.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      '@$username',
                      style: context.text.labelLarge?.copyWith(
                        color: context.colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (bio != null && bio!.isNotEmpty) ...[
            const SizedBox(height: Space.md),
            Text(
              bio!,
              style: context.text.bodyLarge?.copyWith(
                color: context.colors.onPrimaryContainer,
              ),
            ),
          ],
          if (actions != null) ...[const SizedBox(height: Space.md), actions!],
        ],
      ),
    ),
  );
}
