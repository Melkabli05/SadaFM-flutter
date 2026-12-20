import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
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
      body: PageBody(
        topPadding: Space.sm,
        children: [
          const DemoNote(),
          MemberIdentityHeader(
            name: p.name,
            username: 'jilali',
            avatarUrl: null,
            imageOrigin: null,
            spokenLanguages: const ['ar'],
            learningLanguages: p.learning.keys.toList(),
            actions: FilledButton.tonal(
              style: context.tonalActionStyle,
              onPressed: () => context.push('/edit-profile'),
              child: Text(context.l.editProfile),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => context.push('/connections'),
              child: Text(
                '${demoFollowers.difference(ref.watch(blocksProvider)).length} ${context.l.followers} · ${ref.watch(followsProvider).length} ${context.l.following}',
              ),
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
            child: Text(context.l.languages, style: context.text.titleLarge),
          ),
          const SizedBox(height: Space.sm),
          const ProfileLanguageTile(code: 'ar'),
          if (p.learning.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            ProfileLearningTiles(
              tiles: [
                for (final entry in p.learning.entries)
                  ProfileLanguageTile(code: entry.key, level: entry.value),
              ],
            ),
          ],
          const SizedBox(height: Space.lg),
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
        ],
      ),
    );
  }
}
