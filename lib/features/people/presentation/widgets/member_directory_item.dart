import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_open_button.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_identity_row.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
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
    super.key,
  });

  final MemberSummary member;
  final Uri imageOrigin;
  final bool isMatchCard;
  final bool showLiveNotifications;
  final bool isBusy;
  final bool isNewFollower;
  final VoidCallback onOpenProfile;
  final VoidCallback onToggleFollow;
  final VoidCallback onOpenLiveNotifications;
  final VoidCallback onBlock;
  final VoidCallback onJoinRoom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final actions = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!member.following)
          TextButton(
            onPressed: isBusy ? null : onToggleFollow,
            child: isBusy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    member.followsMe
                        ? context.l.alertFollowBack
                        : context.l.follow,
                  ),
          )
        else
          DmOpenButton(peerId: member.id),
        if (showLiveNotifications)
          IconButton(
            tooltip: context.l.liveNotifications,
            onPressed: isBusy ? null : onOpenLiveNotifications,
            icon: const Icon(Icons.notifications_active_outlined),
          ),
        _menu(context),
      ],
    );
    final identity = PeopleIdentityRow(
      name: member.name,
      avatarUrl: member.avatarUrl,
      imageOrigin: imageOrigin,
      subtitle: isMatchCard
          ? '@${member.username}'
          : '@${member.username} · ${languageLabel(context, member.language)}',
      country: countryLabel(context, member.countryCode),
      relationship: switch ((member.following, member.followsMe)) {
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
      actions: isMatchCard ? null : actions,
    );
    if (!isMatchCard) return identity;
    final matchReason = member.matchExplanation?.reasons
        .where(
          (reason) =>
              reason.code != 'NATIVE_TARGET_MATCH' &&
              reason.code != 'TARGET_NATIVE_MATCH' &&
              matchReasonText(context, reason).isNotEmpty,
        )
        .firstOrNull;
    final languages = Wrap(
      spacing: Space.sm,
      runSpacing: Space.xs,
      children: [
        _LanguageSummary(
          label: context.l.theySpeak,
          languages: member.nativeLanguages.isEmpty
              ? [member.language]
              : member.nativeLanguages,
          foreground: colors.primary,
        ),
        if (member.learningLanguages.isNotEmpty)
          _LanguageSummary(
            label: context.l.theyAreLearning,
            languages: member.learningLanguages,
            foreground: colors.tertiary,
          ),
      ],
    );
    return Card(
      margin: const EdgeInsets.only(bottom: Space.xs),
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            identity,
            LayoutBuilder(
              builder: (context, bounds) {
                if (bounds.maxWidth < 340 ||
                    SadaLayout.stacksForLargeText(context)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      languages,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: actions,
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: languages),
                    actions,
                  ],
                );
              },
            ),
            if (matchReason != null) MatchReasonLabel(matchReason),
            if (member.matchExplanation?.score case final score?)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: Space.xs),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text(context.l.partnerMatchDetails),
                children: [Text(context.l.partnerMatchScore(score))],
              ),
            if (member.liveRoomId != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onJoinRoom,
                  icon: const Icon(Icons.headphones_outlined),
                  label: Text(context.l.joinLiveRoom),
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

class _LanguageSummary extends StatelessWidget {
  const _LanguageSummary({
    required this.label,
    required this.languages,
    required this.foreground,
  });

  final String label;
  final List<String> languages;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: context.text.bodySmall?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
      children: [
        TextSpan(text: '$label '),
        TextSpan(
          text: languages
              .map((code) => languageLabel(context, code))
              .join(', '),
          style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
