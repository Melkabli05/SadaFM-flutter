import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class ChatRecipientRow extends StatelessWidget {
  const ChatRecipientRow({
    required this.name,
    required this.onTap,
    this.username,
    this.avatarUrl,
    this.imageOrigin,
    this.recent = false,
    this.first = true,
    this.last = true,
    super.key,
  });

  final String name;
  final String? username, avatarUrl;
  final Uri? imageOrigin;
  final VoidCallback onTap;
  final bool recent, first, last;

  @override
  Widget build(BuildContext context) {
    final handle = username?.trim();
    final shape = first && last
        ? SadaShapes.large
        : first
        ? SadaShapes.connectedTop
        : last
        ? SadaShapes.connectedBottom
        : SadaShapes.small;
    final colors = context.colors;
    return Material(
      color: recent
          ? Color.lerp(colors.surfaceContainerLow, colors.primaryContainer, .42)
          : colors.surfaceContainerLow,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: Space.xxxxl,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.md),
        leading: ExcludeSemantics(
          child: PersonAvatar(
            name,
            radius: 19,
            imageUrl: avatarUrl,
            imageOrigin: imageOrigin,
          ),
        ),
        title: Text(
          name,
          style: context.text.titleSmall?.copyWith(
            color: recent ? colors.onPrimaryContainer : colors.onSurface,
          ),
        ),
        subtitle: handle == null || handle.isEmpty
            ? null
            : Text(
                handle.startsWith('@') ? handle : '@$handle',
                textDirection: TextDirection.ltr,
              ),
        trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right)),
        onTap: onTap,
      ),
    );
  }
}

class ChatRecipientHeading extends StatelessWidget {
  const ChatRecipientHeading(this.label, {this.recent = false, super.key});

  final String label;
  final bool recent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      Space.xs,
      Space.md,
      Space.xs,
      Space.sm,
    ),
    child: Semantics(
      header: true,
      child: Row(
        spacing: Space.sm,
        children: [
          if (recent)
            const SadaAccentIcon(
              icon: Icons.history_rounded,
              accent: SadaAccent.ocean,
              extent: 24,
            ),
          Flexible(child: Text(label, style: context.text.titleSmall)),
        ],
      ),
    ),
  );
}
