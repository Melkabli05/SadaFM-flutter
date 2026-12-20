import 'package:sadafm_mobile/features/connections/presentation/widgets/follow_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_identity_row.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';

class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});
  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  String query = '';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l.people)),
    body: PageBody(
      topPadding: Space.sm,
      children: [
        const DemoNote(),
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            hintText: context.l.search,
          ),
        ),
        const SizedBox(height: Space.md),
        if (!demoPeople.any(
          (p) =>
              !ref.watch(blocksProvider).contains(p.id) &&
              '${p.name} ${languageLabel(context, p.language)}'
                  .toLowerCase()
                  .contains(query.trim().toLowerCase()),
        ))
          EmptyContent(icon: Icons.search_off, text: context.l.noPeople),
        for (final p in demoPeople.where(
          (p) =>
              !ref.watch(blocksProvider).contains(p.id) &&
              '${p.name} ${languageLabel(context, p.language)}'
                  .toLowerCase()
                  .contains(query.trim().toLowerCase()),
        ))
          PeopleIdentityRow(
            name: p.name,
            subtitle: languageLabel(context, p.language),
            onOpenProfile: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (c) => SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PersonAvatar(p.name, radius: 42),
                      const SizedBox(height: Space.md),
                      Text(p.name, style: Theme.of(c).textTheme.headlineSmall),
                      Text(languageLabel(c, p.language)),
                      const SizedBox(height: Space.lg),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(c);
                          context.push('/chat/${p.id}');
                        },
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: Text(c.l.message),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          if (await confirmAction(
                                c,
                                c.l.blockConfirm,
                                action: c.l.block,
                                isDestructive: true,
                              ) &&
                              c.mounted) {
                            ref.read(blocksProvider.notifier).block(p.id);
                            Navigator.pop(c);
                          }
                        },
                        icon: const Icon(Icons.block),
                        label: Text(c.l.block),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: FollowButton(userId: p.id),
          ),
      ],
    ),
  );
}
