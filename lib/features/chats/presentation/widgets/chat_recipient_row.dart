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
    this.first = true,
    this.last = true,
    super.key,
  });

  final String name;
  final String? username, avatarUrl;
  final Uri? imageOrigin;
  final VoidCallback onTap;
  final bool first, last;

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
    return Material(
      color: context.colors.surfaceContainerLow,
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
        title: Text(name, style: context.text.titleSmall),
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
  const ChatRecipientHeading(this.label, {super.key});

  final String label;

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
      child: Text(label, style: context.text.titleSmall),
    ),
  );
}
