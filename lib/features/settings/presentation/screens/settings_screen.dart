import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_appearance.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_index.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({this.category, super.key});
  final SettingsCategory? category;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(category?.title(context) ?? context.l.settings)),
    body: SafeArea(
      child: PageBody(
        topPadding: Space.sm,
        children: [
          const DemoNote(),
          if (category == null)
            SettingsIndex(
              appearance: appearanceSummary(
                context,
                ref.watch(themeProvider),
                ref.watch(localeProvider),
              ),
              demo: true,
              categories: const [
                SettingsCategory.appearance,
                SettingsCategory.privacy,
              ],
              onOpen: (category) => context.push('/settings/${category.name}'),
            ),
          if (category == SettingsCategory.appearance) ...[
            const SizedBox(height: Space.sm),
            SettingsAppearance(
              theme: ref.watch(themeProvider),
              locale: ref.watch(localeProvider),
              allowSystemLocale: true,
              onTheme: ref.read(themeProvider.notifier).select,
              onLocale: ref.read(localeProvider.notifier).select,
            ),
          ],
          if (category == SettingsCategory.privacy) ...[
            Material(
              color: context.colors.surfaceContainerLow,
              shape: SadaShapes.surface,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.block),
                title: Text(context.l.blockedPeople),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/blocks'),
              ),
            ),
            const SizedBox(height: Space.sm),
            Text(context.l.settingsDemo, style: context.text.bodySmall),
          ],
        ],
      ),
    ),
  );
}
