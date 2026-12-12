import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this)!;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

class PersonAvatar extends StatelessWidget {
  const PersonAvatar(
    this.name, {
    super.key,
    this.radius = 24,
    this.imageUrl,
    this.imageOrigin,
  });
  final String name;
  final double radius;
  final String? imageUrl;
  final Uri? imageOrigin;

  Uri? get resolvedImage {
    final value = imageUrl;
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.hasScheme) return uri.scheme == 'https' ? uri : null;
    if (uri.hasAuthority || imageOrigin == null) return null;
    return imageOrigin!.resolveUri(uri);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tones = [
      (c.tertiaryContainer, c.onTertiaryContainer),
      (c.primaryContainer, c.onPrimaryContainer),
      (c.secondaryContainer, c.onSecondaryContainer),
    ];
    final (bg, fg) =
        tones[name.codeUnits.fold<int>(0, (sum, n) => sum + n) % tones.length];
    final initials = Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
    );
    final uri = resolvedImage;
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      foregroundColor: fg,
      child: uri == null
          ? initials
          : ClipOval(
              child: Image.network(
                uri.toString(),
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                semanticLabel: name,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : initials,
                errorBuilder: (context, error, stackTrace) => initials,
              ),
            ),
    );
  }
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => ListView(
      padding: EdgeInsets.symmetric(
        horizontal: bounds.maxWidth > 840
            ? (bounds.maxWidth - 840) / 2 + Space.page
            : bounds.maxWidth < 360
            ? Space.lg
            : Space.page,
        vertical: Space.xl,
      ),
      children: children,
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {this.subtitle, this.trailing, super.key});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.text.headlineSmall),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: Space.sm), trailing!],
        ],
      ),
      if (subtitle != null) ...[
        const SizedBox(height: Space.xs),
        Text(subtitle!, style: context.text.bodyMedium),
      ],
    ],
  );
}

class DemoNote extends StatelessWidget {
  const DemoNote({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.md),
    child: Row(
      children: [
        Icon(
          Icons.science_outlined,
          size: 16,
          color: context.colors.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(context.l.demo, style: context.text.labelSmall)),
      ],
    ),
  );
}

class EmptyContent extends StatelessWidget {
  const EmptyContent({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: ShapeDecoration(
              color: context.colors.primaryContainer,
              shape: SadaShapes.expressiveSurface,
            ),
            child: Icon(
              icon,
              size: 32,
              color: context.colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: Space.lg),
          Text(
            text,
            textAlign: TextAlign.center,
            style: context.text.titleMedium,
          ),
        ],
      ),
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context,
  String title, {
  String? description,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: description == null ? null : Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
