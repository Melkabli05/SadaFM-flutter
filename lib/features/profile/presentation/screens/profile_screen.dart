import 'package:sadafm_mobile/features/achievements/presentation/widgets/achievement_preview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.profile),
        actions: [
          IconButton(
            tooltip: context.l.settings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: PageBody(
        children: [
          const DemoNote(),
          Center(child: PersonAvatar(p.name, radius: 44)),
          const SizedBox(height: 12),
          Text(
            p.name,
            textAlign: TextAlign.center,
            style: context.text.profileName,
          ),
          Text('@jilali · ${context.l.country}', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.push('/connections'),
            child: Text(
              '${demoFollowers.difference(ref.watch(blocksProvider)).length} ${context.l.followers} · ${ref.watch(followsProvider).length} ${context.l.following}',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            style: context.tonalActionStyle,
            onPressed: () => context.push('/edit-profile'),
            child: Text(context.l.editProfile),
          ),
          const SizedBox(height: 20),
          Text(context.l.aboutMe, style: context.text.titleLarge),
          if (p.bio.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(p.bio),
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => context.push('/edit-profile'),
                icon: const Icon(Icons.add),
                label: Text(context.l.addBio),
              ),
            ),
          const SizedBox(height: 20),
          Text(
            context.l.languages,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Card(
            color: context.colors.surfaceContainerLow,
            child: ListTile(
              title: Text(context.l.arabic),
              subtitle: Text(context.l.native),
              leading: CircleAvatar(
                backgroundColor: context.colors.primaryContainer,
                foregroundColor: context.colors.onPrimaryContainer,
                child: const Icon(Icons.record_voice_over_outlined),
              ),
            ),
          ),
          for (final entry in p.learning.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Card(
                color: context.colors.surfaceContainerLow,
                child: ListTile(
                  title: Text(languageLabel(context, entry.key)),
                  subtitle: Text(
                    '${context.l.learning} · ${levelLabel(context, entry.value)}',
                  ),
                  leading: CircleAvatar(
                    backgroundColor: context.colors.tertiaryContainer,
                    foregroundColor: context.colors.onTertiaryContainer,
                    child: const Icon(Icons.translate),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          Text(
            context.l.achievements,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const AchievementPreview(),
        ],
      ),
    );
  }
}
