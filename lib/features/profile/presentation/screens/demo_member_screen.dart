import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/public_profile_presentation.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/join_demo_room.dart';

const _demoConversationDetails = {
  'chadia': ProfileDetails(
    interests: ['TRAVEL', 'BOOKS'],
    learningObjectives: ['CONFIDENCE_SPEAKING'],
  ),
  'omar': ProfileDetails(
    interests: ['TRAVEL', 'FOOD'],
    learningObjectives: ['TRAVEL'],
  ),
};

/// Demo is deliberately isolated from member, messaging and room APIs.
class DemoMemberScreen extends ConsumerWidget {
  const DemoMemberScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = demoPeople.where((person) => person.id == id).firstOrNull;
    final blocked = ref.watch(blocksProvider).contains(id);
    if (person == null || blocked) {
      return PublicProfileFrame(
        children: [
          const DemoNote(),
          EmptyContent(icon: Icons.person_outline, text: context.l.empty),
        ],
      );
    }
    final meta = demoPersonMeta[id];
    final following = ref.watch(followsProvider).contains(id);
    final hasChat = ref.watch(
      chatProvider.select((state) => state.messages[id]?.isNotEmpty == true),
    );
    final room = demoPersonLiveRoom(meta?.liveRoomId);
    final current =
        room != null &&
        ref.watch(
          roomSessionProvider.select((session) => session.room?.id == room.id),
        );
    final learning = meta?.learning;
    final details = _demoConversationDetails[id];
    final spoken = baseLanguageCode(person.language);
    final relevantLanguage = ref.watch(
      profileProvider.select(
        (profile) => profile.learning.keys.any(
          (code) => baseLanguageCode(code) == spoken,
        ),
      ),
    );
    void toggle() => ref.read(followsProvider.notifier).toggle(id);

    return PublicProfileFrame(
      share: IconButton(
        tooltip: context.l.shareProfile,
        style: IconButton.styleFrom(
          backgroundColor: context.colors.primaryContainer,
          foregroundColor: context.colors.onPrimaryContainer,
          minimumSize: const Size.square(Space.xxxxl),
        ),
        icon: const Icon(Icons.share_outlined),
        onPressed: () => showAdaptiveDialog<void>(
          context: context,
          builder: (context) => AlertDialog.adaptive(
            title: Text(context.l.shareProfile),
            content: Text(context.l.demoProfileShareUnavailable),
            actions: [
              TextButton(
                onPressed: Navigator.of(context).pop,
                child: Text(context.l.close),
              ),
            ],
          ),
        ),
      ),
      onBlock: () async {
        if (await confirmAction(
              context,
              context.l.blockConfirm,
              description: context.l.blockEffect,
              action: context.l.block,
              isDestructive: true,
            ) &&
            context.mounted) {
          ref.read(blocksProvider.notifier).block(id);
          context.canPop() ? context.pop() : context.go('/people');
        }
      },
      children: [
        const DemoNote(),
        const SizedBox(height: Space.sm),
        MemberIdentityHeader(
          name: person.name,
          username: person.id,
          avatarUrl: demoAvatarFor(person.name),
          imageOrigin: null,
          spokenLanguages: [person.language],
          learningLanguages: [?learning],
          compactPublic: true,
          actions: PublicProfileActions(
            primary: (style) => FilledButton.icon(
              style: style,
              icon: Icon(
                hasChat
                    ? Icons.chat_bubble_outline
                    : Icons.waving_hand_outlined,
              ),
              label: Text(
                hasChat ? context.l.message : context.l.peopleQuickHi,
              ),
              onPressed: () => context.push(
                '/chat/${Uri.encodeComponent(id)}',
                extra: hasChat ? null : DmGreetingEntry(id, [person.language]),
              ),
            ),
            following: following,
            followsMe: demoFollowers.contains(id),
            onToggleFollow: toggle,
            onLiveAlerts: () => showModalBottomSheet<void>(
              context: context,
              useSafeArea: true,
              builder: (_) => Consumer(
                builder: (context, ref, _) {
                  final muted = ref
                      .watch(demoMutedLiveAlertsProvider)
                      .contains(id);
                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(Space.md),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const DemoNote(),
                          SwitchListTile.adaptive(
                            title: Text(context.l.liveNotifications),
                            subtitle: Text(
                              context.l.liveNotificationsDescription(
                                person.name,
                              ),
                            ),
                            value: !muted,
                            onChanged: (_) => ref
                                .read(demoMutedLiveAlertsProvider.notifier)
                                .toggle(id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (room != null)
          PublicProfileRoomCard(
            title: room.title,
            language: room.language,
            count: room.count,
            current: current,
            onOpen: () {
              if (current) {
                context.push('/room/${Uri.encodeComponent(room.id)}');
              } else {
                joinDemoRoom(context, ref, room);
              }
            },
          ),
        const SizedBox(height: Space.lg),
        Semantics(
          header: true,
          child: Text(context.l.languages, style: context.text.titleLarge),
        ),
        const SizedBox(height: Space.sm),
        ProfileLanguageTile(code: person.language),
        if (learning != null) ...[
          const SizedBox(height: Space.xs),
          ProfileLearningTiles(
            tiles: [
              ProfileLanguageTile(
                code: learning,
                level: id == 'chadia' ? 'INTERMEDIATE' : 'BEGINNER',
              ),
            ],
          ),
        ],
        if (meta?.bio case final bio?) ...[
          const SizedBox(height: Space.lg),
          Semantics(
            header: true,
            child: Text(context.l.aboutMe, style: context.text.titleLarge),
          ),
          const SizedBox(height: Space.xs),
          Text(bio),
        ],
        if (relevantLanguage) ...[
          const SizedBox(height: Space.md),
          MatchReasonLabel(MatchReason('NATIVE_TARGET_MATCH', [spoken])),
        ],
        if (details != null) ...[
          const SizedBox(height: Space.lg),
          ProfileDetailsSummary(details),
        ],
      ],
    );
  }
}
