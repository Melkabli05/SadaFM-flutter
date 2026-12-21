import 'package:sadafm_mobile/features/connections/presentation/widgets/follow_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class ConnectionsScreen extends ConsumerWidget {
  const ConnectionsScreen({
    super.key,
    this.blockedOnly = false,
    this.showFollowing = false,
  });
  final bool blockedOnly, showFollowing;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final follows = ref.watch(followsProvider);
    final blocks = ref.watch(blocksProvider);
    Widget list(Set<String> ids, String empty) => ListView(
      key: PageStorageKey(empty),
      padding: const EdgeInsets.all(Space.lg),
      children: [
        const DemoNote(),
        if (ids.isEmpty)
          EmptyContent(
            icon: blockedOnly ? Icons.block_outlined : Icons.people_outline,
            text: empty,
          ),
        for (final p in demoPeople.where((p) => ids.contains(p.id)))
          ListTile(
            leading: PersonAvatar(p.name),
            title: Text(p.name),
            subtitle: Text(languageLabel(context, p.language)),
            onTap: blockedOnly ? null : () => context.push('/chat/${p.id}'),
            trailing: blockedOnly
                ? TextButton(
                    onPressed: () =>
                        ref.read(blocksProvider.notifier).unblock(p.id),
                    child: Text(context.l.unblock),
                  )
                : FollowButton(userId: p.id),
          ),
      ],
    );
    if (blockedOnly) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l.blockedPeople)),
        body: list(blocks, context.l.noBlocks),
      );
    }
    return DefaultTabController(
      length: 2,
      initialIndex: showFollowing ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l.connections),
          bottom: TabBar(
            tabs: [
              Tab(text: context.l.followers),
              Tab(text: context.l.following),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            list(demoFollowers.difference(blocks), context.l.noFollowers),
            list(follows, context.l.noFollowing),
          ],
        ),
      ),
    );
  }
}
