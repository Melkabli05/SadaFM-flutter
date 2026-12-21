import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_open_button.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_identity_row.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';
import 'package:sadafm_mobile/l10n/country_labels.dart';

class MemberDirectoryItem extends StatelessWidget {
  const MemberDirectoryItem({
    required this.member,
    required this.imageOrigin,
    required this.isMatchCard,
    required this.showLiveNotifications,
    required this.isBusy,
    required this.onOpenProfile,
    required this.onToggleFollow,
    required this.onOpenLiveNotifications,
    required this.onBlock,
    required this.onJoinRoom,
    this.isNewFollower = false,
    this.hasKnownChat = false,
    this.showConnectionActions = false,
    this.shape = SadaShapes.large,
    super.key,
  });

  final MemberSummary member;
  final Uri imageOrigin;
  final bool isMatchCard;
  final bool showLiveNotifications;
  final bool isBusy;
  final bool isNewFollower;
  final bool hasKnownChat;
  final bool showConnectionActions;
  final ShapeBorder shape;
  final VoidCallback onOpenProfile;
  final VoidCallback onToggleFollow;
  final VoidCallback onOpenLiveNotifications;
  final VoidCallback onBlock;
  final VoidCallback onJoinRoom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final connections = showConnectionActions || showLiveNotifications;
    final actions = !connections
        ? DmOpenButton(
            key: ValueKey(member.id),
            peerId: member.id,
            peerName: member.name,
            offerGreeting: true,
            peerSpokenLanguages: member.nativeLanguages.isNotEmpty
                ? member.nativeLanguages
                : [if (member.language.isNotEmpty) member.language],
            hasKnownChat: hasKnownChat,
          )
        : Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!member.following)
                Tooltip(
                  message: member.followsMe
                      ? context.l.peopleFollowBackPerson(member.name)
                      : context.l.peopleFollowPerson(member.name),
                  child: isBusy
                      ? FilledButton.tonalIcon(
                          style: context.tonalActionStyle,
                          onPressed: null,
                          icon: const SizedBox.square(
                            dimension: Space.lg,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          label: Text(
                            member.followsMe
                                ? context.l.alertFollowBack
                                : context.l.follow,
                          ),
                        )
                      : FilledButton.tonal(
                          style: context.tonalActionStyle,
                          onPressed: onToggleFollow,
                          child: Text(
                            member.followsMe
                                ? context.l.alertFollowBack
                                : context.l.follow,
                          ),
                        ),
                )
              else
                Tooltip(
                  message: context.l.peopleMessagePerson(member.name),
                  child: DmOpenButton(peerId: member.id),
                ),
              if (showLiveNotifications)
                IconButton(
                  tooltip: context.l.liveNotifications,
                  onPressed: isBusy ? null : onOpenLiveNotifications,
                  icon: const Icon(Icons.notifications_active_outlined),
                ),
              if (showConnectionActions || showLiveNotifications)
                _menu(context),
            ],
          );
    final matchReason = member.matchExplanation?.reasons
        .where(
          (reason) =>
              (reason.code == 'SHARED_INTERESTS' ||
                  reason.code == 'SHARED_OBJECTIVES') &&
              reason.values.isNotEmpty &&
              matchReasonText(context, reason).isNotEmpty,
        )
        .firstOrNull;
    final languages = PeopleLanguages(
      spoken: member.nativeLanguages.isEmpty
          ? [member.language]
          : member.nativeLanguages,
      learning: member.learningLanguages,
    );
    final identity = PeopleIdentityRow(
      name: member.name,
      avatarUrl: member.avatarUrl,
      imageOrigin: imageOrigin,
      username: connections ? member.username : null,
      country: connections ? countryLabel(context, member.countryCode) : null,
      relationship: !connections
          ? null
          : switch ((member.following, member.followsMe)) {
              (true, true) => context.l.connectionMutual,
              (false, true) => context.l.connectionFollowsYou,
              (true, false) => context.l.connectionYouFollow,
              _ => null,
            },
      relationshipIcon: member.following && member.followsMe
          ? Icons.sync_alt
          : Icons.person_outline,
      badge: isNewFollower ? context.l.connectionNewFollower : null,
      onOpenProfile: onOpenProfile,
      supporting: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xxs,
        children: [
          languages,
          if (isMatchCard && matchReason != null) MatchReasonLabel(matchReason),
          if (!connections && member.liveRoomId != null)
            SadaStatusCue(icon: Icons.graphic_eq, label: context.l.live),
        ],
      ),
      actions: actions,
    );
    return Material(
      color: colors.surfaceContainerLow,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            identity,
            if (connections && member.liveRoomId != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Tooltip(
                  message: context.l.peopleJoinPersonRoom(member.name),
                  child: TextButton.icon(
                    onPressed: onJoinRoom,
                    icon: const Icon(Icons.headphones_outlined),
                    label: Text(context.l.joinLiveRoom),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _menu(BuildContext context) => PopupMenuButton<String>(
    tooltip: context.l.moreActions,
    enabled: !isBusy,
    onSelected: (value) {
      if (value == 'block') onBlock();
      if (value == 'unfollow') onToggleFollow();
    },
    itemBuilder: (context) => [
      if (member.following)
        PopupMenuItem(value: 'unfollow', child: Text(context.l.unfollow)),
      PopupMenuItem(value: 'block', child: Text(context.l.block)),
    ],
  );
}
