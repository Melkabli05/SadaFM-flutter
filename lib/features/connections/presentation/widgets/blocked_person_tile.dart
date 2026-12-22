import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// A blocked person's identity is read-only; only Unblock is actionable.
class BlockedPersonTile extends StatelessWidget {
  const BlockedPersonTile({
    required this.name,
    required this.details,
    required this.onUnblock,
    this.avatarUrl,
    this.imageOrigin,
    this.busy = false,
    super.key,
  });

  final String name;
  final List<String> details;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final bool busy;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) => Card.filled(
    color: context.colors.surfaceContainerLow,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final stacked =
            bounds.maxWidth < SadaBreakpoints.extraCompact ||
            SadaLayout.stacksForLargeText(context, at: 14);
        final action = TextButton(
          onPressed: busy ? null : onUnblock,
          child: Text(context.l.unblock),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              titleAlignment: ListTileTitleAlignment.center,
              leading: PersonAvatar(
                name,
                imageUrl: avatarUrl,
                imageOrigin: imageOrigin,
              ),
              title: Text(name),
              subtitle: details.isEmpty
                  ? null
                  : Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xxs,
                      children: [
                        for (final detail in details)
                          Text(
                            detail,
                            textDirection: detail.startsWith('@')
                                ? TextDirection.ltr
                                : null,
                          ),
                      ],
                    ),
              trailing: stacked ? null : action,
            ),
            if (stacked)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: Space.sm),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: action,
                ),
              ),
          ],
        );
      },
    ),
  );
}
