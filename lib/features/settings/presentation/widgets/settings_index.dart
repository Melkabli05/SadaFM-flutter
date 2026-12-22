import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';

/// A shared mobile index. Callers expose only categories they can actually open.
class SettingsIndex extends StatelessWidget {
  const SettingsIndex({
    required this.categories,
    required this.onOpen,
    this.appearance,
    this.demo = false,
    super.key,
  });

  final List<SettingsCategory> categories;
  final ValueChanged<SettingsCategory> onOpen;
  final String? appearance;
  final bool demo;

  static bool _accountCategory(SettingsCategory category) =>
      category == SettingsCategory.privacy ||
      category == SettingsCategory.account;

  @override
  Widget build(BuildContext context) {
    final showAppearance = categories.contains(SettingsCategory.appearance);
    final experience = categories
        .where(
          (category) =>
              category != SettingsCategory.appearance &&
              !_accountCategory(category),
        )
        .toList();
    final account = categories.where(_accountCategory).toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showAppearance || experience.isNotEmpty) ...[
              _Heading(context.l.settingsExperience),
              if (showAppearance)
                _SettingsDestination(
                  category: SettingsCategory.appearance,
                  onTap: () => onOpen(SettingsCategory.appearance),
                  subtitle:
                      appearance ??
                      SettingsCategory.appearance.summary(context),
                  shape: SadaShapes.expressiveSurface,
                  featured: true,
                ),
              if (showAppearance && experience.isNotEmpty)
                const SizedBox(height: Space.sm),
              _group(context, experience),
            ],
            if (account.isNotEmpty) ...[
              const SizedBox(height: Space.lg),
              if (!demo) _Heading(context.l.settingsYourAccount),
              _group(context, account),
            ],
          ],
        ),
      ),
    );
  }

  Widget _group(BuildContext context, List<SettingsCategory> group) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Space.xxs,
    children: [
      for (final (index, category) in group.indexed)
        _SettingsDestination(
          category: category,
          subtitle: demo && category == SettingsCategory.privacy
              ? context.l.blockedPeople
              : category.summary(context),
          onTap: () => onOpen(category),
          shape: group.length == 1
              ? SadaShapes.surface
              : index == 0
              ? SadaShapes.connectedTop
              : index == group.length - 1
              ? SadaShapes.connectedBottom
              : SadaShapes.extraSmall,
        ),
    ],
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(
      start: Space.xs,
      bottom: Space.sm,
    ),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: context.text.titleSmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class _SettingsDestination extends StatelessWidget {
  const _SettingsDestination({
    required this.category,
    required this.subtitle,
    required this.shape,
    required this.onTap,
    this.featured = false,
  });

  final SettingsCategory category;
  final String subtitle;
  final OutlinedBorder shape;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tight =
        SadaLayout.stacksForLargeText(context, at: 14) &&
        MediaQuery.sizeOf(context).width < 380;
    final strong = featured && !MediaQuery.highContrastOf(context);
    final ink = strong ? colors.onTertiaryContainer : colors.onSurface;
    return Material(
      color: strong ? colors.tertiaryContainer : colors.surfaceContainerLow,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey('settings-category-${category.name}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.md),
        horizontalTitleGap: Space.sm,
        minTileHeight: featured ? 72 : 60,
        leading: tight
            ? null
            : ExcludeSemantics(
                child: Container(
                  width: featured ? Space.xxxxl : Space.xxxl,
                  height: featured ? Space.xxxxl : Space.xxxl,
                  decoration: ShapeDecoration(
                    color: strong
                        ? colors.surfaceContainerLowest
                        : category.tone(colors),
                    shape: featured
                        ? SadaShapes.expressiveSurface
                        : SadaShapes.large,
                  ),
                  child: Icon(category.icon, color: category.ink(colors)),
                ),
              ),
        title: Text(
          category.title(context),
          style:
              (featured ? context.text.sectionTitle : context.text.titleSmall)
                  ?.copyWith(color: ink),
        ),
        subtitle: Text(
          subtitle,
          style: context.text.bodySmall?.copyWith(
            color: strong ? ink : colors.onSurfaceVariant,
          ),
        ),
        trailing: tight
            ? null
            : ExcludeSemantics(child: Icon(Icons.chevron_right, color: ink)),
        onTap: onTap,
      ),
    );
  }
}
