import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_connections.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/owner_profile_sections.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_live_room_card.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    final room = ref.watch(roomSessionProvider).room;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.myProfile),
        actions: [
          IconButton(
            tooltip: context.l.settings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          topPadding: Space.sm,
          children: [
            const DemoNote(),
            MemberIdentityHeader(
              name: p.name,
              username: p.username,
              avatarUrl: p.avatarUrl,
              countryCode: p.countryCode,
              imageOrigin: null,
              spokenLanguages: const ['ar'],
              learningLanguages: p.learning.keys.toList(),
              summary: ProfileConnections(
                followers: demoFollowers
                    .difference(ref.watch(blocksProvider))
                    .length,
                following: ref.watch(followsProvider).length,
                onFollowers: () => context.push('/connections'),
                onFollowing: () => context.push('/connections?tab=following'),
              ),
              actions: OwnerProfileEditButton(
                onPressed: () => context.push('/edit-profile'),
              ),
            ),
            const SizedBox(height: Space.lg),
            if (room?.owned == true) ...[
              ProfileLiveRoomCard(
                title: room!.title,
                count: room.count,
                preview: true,
                onReturnToRoom: () => context.push('/room/${room.id}'),
              ),
              const SizedBox(height: Space.lg),
            ],
            Semantics(
              header: true,
              child: Text(
                context.l.languages,
                style: context.text.sectionTitle,
              ),
            ),
            const SizedBox(height: Space.sm),
            ProfileLanguageTile(
              code: 'ar',
              paired: p.learning.length == 1,
              ownerLayout: true,
            ),
            if (p.learning.isNotEmpty) ...[
              SizedBox(height: p.learning.length == 1 ? Space.xxs : Space.sm),
              ProfileLearningTiles(
                ownerLayout: true,
                tiles: [
                  for (final entry in p.learning.entries)
                    ProfileLanguageTile(
                      code: entry.key,
                      level: entry.value,
                      paired: p.learning.length == 1,
                      ownerLayout: true,
                    ),
                ],
              ),
            ],
            const SizedBox(height: Space.lg),
            SectionHeading(context.l.aboutMe),
            if (p.bio.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Space.xs),
                child: OwnerProfileBio(p.bio),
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
            const SizedBox(height: Space.lg),
            ProfileDetailsSummary(p.details),
            if (p.memberSince case final since?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.md),
                child: Text(
                  context.l.memberSince(
                    MaterialLocalizations.of(context).formatMonthYear(since),
                  ),
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
