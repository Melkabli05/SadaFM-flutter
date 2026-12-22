import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The native AppBar owns navigation; the title slots share compact identity
/// and confirmed status between preview and signed-in conversations.
class ChatThreadTitle extends StatelessWidget {
  const ChatThreadTitle({
    required this.name,
    this.avatar,
    this.imageOrigin,
    this.handle,
    this.status,
    super.key,
  });

  final String name;
  final String? avatar, handle, status;
  final Uri? imageOrigin;

  static double toolbarHeight(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    return (scale.scale(17) * 1.3 + scale.scale(12) * 1.3 + Space.md).clamp(
      56.0,
      double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final username = handle?.trim();
    final metadata =
        status ??
        (username == null || username.isEmpty
            ? null
            : username.startsWith('@')
            ? username
            : '@$username');
    return Row(
      spacing: Space.sm,
      children: [
        if (!SadaLayout.stacksForLargeText(context, at: 17))
          ExcludeSemantics(
            child: PersonAvatar(
              name,
              radius: 19,
              imageUrl: avatar,
              imageOrigin: imageOrigin,
            ),
          ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleMedium,
              ),
              if (metadata != null)
                Text(
                  metadata,
                  textDirection: status == null ? TextDirection.ltr : null,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
