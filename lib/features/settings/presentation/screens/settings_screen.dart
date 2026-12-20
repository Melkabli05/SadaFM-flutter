import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({this.category, super.key});
  final SettingsCategory? category;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(category?.title(context) ?? context.l.settings)),
    body: PageBody(
      topPadding: Space.sm,
      children: [
        const DemoNote(),
        if (category == null)
          SettingsCategoryList(
            categories: const [
              SettingsCategory.appearance,
              SettingsCategory.privacy,
            ],
            onOpen: (category) => context.push('/settings/${category.name}'),
          ),
        if (category == SettingsCategory.appearance) ...[
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: 8,
            children: [
              for (final (mode, label, icon) in [
                (ThemeMode.system, context.l.system, Icons.settings_brightness),
                (ThemeMode.light, context.l.light, Icons.light_mode),
                (ThemeMode.dark, context.l.dark, Icons.dark_mode),
              ])
                ChoiceChip(
                  avatar: Icon(icon),
                  showCheckmark: false,
                  label: Text(label),
                  selected: ref.watch(themeProvider) == mode,
                  onSelected: (_) =>
                      ref.read(themeProvider.notifier).select(mode),
                ),
            ],
          ),
          const SizedBox(height: Space.xl),
          Text(
            context.l.language,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: 8,
            children: [
              for (final (locale, label) in [
                (null, context.l.system),
                (const Locale('en'), 'English'),
                (const Locale('fr'), 'Français'),
                (const Locale('ar'), 'العربية'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: ref.watch(localeProvider) == locale,
                  onSelected: (_) =>
                      ref.read(localeProvider.notifier).select(locale),
                ),
            ],
          ),
        ],
        if (category == SettingsCategory.privacy) ...[
          const SizedBox(height: Space.xl),
          Text(
            context.l.privacy,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          ListTile(
            leading: const Icon(Icons.block),
            title: Text(context.l.blockedPeople),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/blocks'),
          ),
          Text(context.l.settingsDemo, style: context.text.bodySmall),
        ],
      ],
    ),
  );
}
