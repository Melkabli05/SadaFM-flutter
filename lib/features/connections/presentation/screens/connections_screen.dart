import 'package:sadafm_mobile/features/connections/presentation/widgets/blocked_person_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/connections/presentation/widgets/connection_tabs.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/widgets/follow_button.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_identity_row.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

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
    final safeTitleHeight = SadaLayout.stacksForLargeText(context)
        ? 88.0
        : null;

    if (blockedOnly) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.l.blockedPeople),
          toolbarHeight: safeTitleHeight,
        ),
        body: SafeArea(
          child: PageBody(
            children: [
              const DemoNote(),
              if (blocks.isEmpty)
                EmptyContent(
                  icon: Icons.block_outlined,
                  text: context.l.noBlocks,
                ),
              for (final person in demoPeople.where(
                (p) => blocks.contains(p.id),
              ))
                BlockedPersonTile(
                  name: person.name,
                  avatarUrl: demoAvatarFor(person.name),
                  details: [languageLabel(context, person.language)],
                  onUnblock: () =>
                      ref.read(blocksProvider.notifier).unblock(person.id),
                ),
            ],
          ),
        ),
      );
    }

    Widget list(Set<String> ids, String empty, String key) {
      final people = demoPeople
          .where((person) => ids.contains(person.id))
          .toList();
      return PageBody(
        key: PageStorageKey(key),
        topPadding: Space.sm,
        children: [
          if (people.isEmpty)
            EmptyContent(icon: Icons.people_outline, text: empty),
          for (final (index, person) in people.indexed)
            Padding(
              key: ValueKey(person.id),
              padding: const EdgeInsets.only(bottom: Space.xxs),
              child: Card.filled(
                color: context.colors.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                shape: PeopleDirectoryLayout.shape(
                  index,
                  people.length,
                  columns: 1,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.xs,
                  ),
                  child: PeopleIdentityRow(
                    name: person.name,
                    avatarUrl: demoAvatarFor(person.name),
                    relationship:
                        follows.contains(person.id) &&
                            demoFollowers.contains(person.id)
                        ? context.l.connectionMutual
                        : null,
                    relationshipIcon: Icons.sync_alt,
                    onOpenProfile: () => context.push(
                      '/people/${Uri.encodeComponent(person.id)}',
                    ),
                    supporting: PeopleLanguages(
                      spoken: [person.language],
                      learning: [?demoPersonMeta[person.id]?.learning],
                    ),
                    actions: FollowButton(
                      userId: person.id,
                      name: person.name,
                      followsMe: demoFollowers.contains(person.id),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    Widget note(BuildContext context) => Padding(
      padding: EdgeInsets.symmetric(
        horizontal: SadaLayout.pageInset(MediaQuery.sizeOf(context).width),
      ),
      child: const DemoNote(),
    );

    final motion = SadaMotion.duration(context, SadaMotion.standard);
    return DefaultTabController(
      length: 2,
      initialIndex: showFollowing ? 1 : 0,
      animationDuration: motion,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l.connections),
          toolbarHeight: safeTitleHeight,
        ),
        body: SafeArea(
          child: Builder(
            builder: (context) {
              final inset = SadaLayout.pageInset(
                MediaQuery.sizeOf(context).width,
              );
              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      inset,
                      Space.xs,
                      inset,
                      Space.sm,
                    ),
                    child: const ConnectionTabs(),
                  ),
                  note(context),
                  Expanded(
                    child: TabBarView(
                      children: [
                        list(
                          demoFollowers.difference(blocks),
                          context.l.noFollowers,
                          'demo-followers',
                        ),
                        list(follows, context.l.noFollowing, 'demo-following'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
