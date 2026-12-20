import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/achievements/presentation/widgets/profile_achievements_section.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/avatar_upload_control.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';

class AccountProfileView extends StatelessWidget {
  const AccountProfileView({
    required this.member,
    required this.imageOrigin,
    required this.roomId,
    this.roomHighlight,
    required this.onUploadAvatar,
    required this.onEditProfile,
    this.onPreviewProfile,
    required this.onOpenFollowers,
    this.hasNewFollowers = false,
    required this.onOpenFollowing,
    required this.onOpenAchievements,
    required this.onSignOut,
    super.key,
  });

  final MemberProfile member;
  final Uri imageOrigin;
  final String? roomId;
  final Widget? roomHighlight;
  final Future<void> Function(List<int> bytes, String contentType)
  onUploadAvatar;
  final VoidCallback onEditProfile;
  final VoidCallback? onPreviewProfile;
  final VoidCallback onOpenFollowers;
  final bool hasNewFollowers;
  final VoidCallback onOpenFollowing;
  final VoidCallback onOpenAchievements;
  final VoidCallback onSignOut;

  bool get _needsConversationStarter {
    final details = member.details;
    return member.bio.trim().isEmpty &&
        details.interests.isEmpty &&
        details.learningObjectives.isEmpty;
  }

  @override
  Widget build(BuildContext context) => PageBody(
    topPadding: Space.sm,
    children: [
      MemberIdentityHeader(
        name: member.name,
        username: member.username,
        avatarUrl: member.avatarUrl,
        imageOrigin: imageOrigin,
        countryCode: member.countryCode,
        spokenLanguages:
            member.nativeLanguages.isEmpty && member.nativeLanguage.isNotEmpty
            ? [member.nativeLanguage]
            : member.nativeLanguages,
        learningLanguages: member.learning,
        avatarBuilder: (avatar) =>
            AvatarUploadControl(upload: onUploadAvatar, ownerAvatar: avatar),
        summary: switch (member.socialStats) {
          final stats? => LayoutBuilder(
            builder: (context, bounds) {
              final links = [
                _ProfileConnectionLink(
                  key: const ValueKey('profile-followers'),
                  title: context.l.followers,
                  count: stats.followerCount,
                  onTap: onOpenFollowers,
                  hasNewFollowers: hasNewFollowers,
                ),
                _ProfileConnectionLink(
                  key: const ValueKey('profile-following'),
                  title: context.l.following,
                  count: stats.followingCount,
                  onTap: onOpenFollowing,
                ),
              ];
              return bounds.maxWidth >= 288 &&
                      !SadaLayout.stacksForLargeText(context, at: 14)
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Space.sm,
                      children: [
                        for (final link in links) Expanded(child: link),
                      ],
                    )
                  : Column(spacing: Space.xs, children: links);
            },
          ),
          null => null,
        },
        actions: LayoutBuilder(
          builder: (context, bounds) {
            final edit = FilledButton.tonalIcon(
              style: context.tonalActionStyle,
              onPressed: onEditProfile,
              icon: const Icon(Icons.edit_outlined),
              label: Text(context.l.editProfile, textAlign: TextAlign.center),
            );
            final preview = onPreviewProfile == null
                ? null
                : TextButton.icon(
                    onPressed: onPreviewProfile,
                    icon: const Icon(Icons.visibility_outlined),
                    label: Text(
                      context.l.previewProfile,
                      textAlign: TextAlign.center,
                    ),
                  );
            if (preview == null) return edit;
            if (bounds.maxWidth < 270 ||
                SadaLayout.stacksForLargeText(context)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [edit, preview],
              );
            }
            return Row(
              spacing: Space.sm,
              children: [
                Expanded(child: edit),
                Flexible(child: preview),
              ],
            );
          },
        ),
      ),
      const SizedBox(height: Space.lg),
      if (roomHighlight case final highlight?) ...[
        highlight,
        const SizedBox(height: Space.lg),
      ],
      const LanguageMatrixSection(userId: 'me', editable: true),
      const SizedBox(height: Space.lg),
      if (_needsConversationStarter) _ConversationStarterCard(onEditProfile),
      if (member.bio.trim().isNotEmpty) ...[
        Semantics(
          header: true,
          child: Text(context.l.aboutMe, style: context.text.titleLarge),
        ),
        const SizedBox(height: Space.xs),
        Text(member.bio.trim()),
        const SizedBox(height: Space.lg),
      ],
      ProfileDetailsSummary(member.details),
      ProfileAchievementsSection(onOpenGallery: onOpenAchievements),
      if (member.createdAt case final createdAt?)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          child: Text(
            context.l.memberSince(
              MaterialLocalizations.of(context).formatMonthYear(createdAt),
            ),
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      if (roomId == null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            label: Text(context.l.signOut),
          ),
        ),
    ],
  );
}

class _ProfileConnectionLink extends StatelessWidget {
  const _ProfileConnectionLink({
    required this.title,
    required this.count,
    required this.onTap,
    this.hasNewFollowers = false,
    super.key,
  });

  final String title;
  final int count;
  final VoidCallback onTap;
  final bool hasNewFollowers;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      alignment: AlignmentDirectional.centerStart,
      minimumSize: const Size(0, Space.xxxxl),
    ),
    child: Wrap(
      spacing: Space.xs,
      children: [
        Text(
          MaterialLocalizations.of(context).formatDecimal(count),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Text(title),
        if (hasNewFollowers)
          SadaStatusCue(
            icon: Icons.trending_up,
            label: context.l.profileNewFollowers,
            color: SadaAccent.coral.colors(context.colors).ink,
          ),
      ],
    ),
  );
}

class _ConversationStarterCard extends StatelessWidget {
  const _ConversationStarterCard(this.onEditProfile);

  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.tertiaryContainer,
    shape: SadaShapes.expressiveSurface,
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Row(
        children: [
          Icon(Icons.forum_outlined, color: context.colors.onTertiaryContainer),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              context.l.profileCompletionHint,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onTertiaryContainer,
              ),
            ),
          ),
          const SizedBox(width: Space.sm),
          IconButton(
            tooltip: context.l.editProfile,
            onPressed: onEditProfile,
            color: context.colors.onTertiaryContainer,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    ),
  );
}
