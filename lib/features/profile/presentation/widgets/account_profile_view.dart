import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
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
    required this.onUploadAvatar,
    required this.onEditProfile,
    required this.onOpenFollowers,
    required this.onOpenFollowing,
    required this.onOpenAchievements,
    required this.onSignOut,
    super.key,
  });

  final MemberProfile member;
  final Uri imageOrigin;
  final String? roomId;
  final Future<void> Function(List<int> bytes, String contentType)
  onUploadAvatar;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenFollowers;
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
        summary: switch (member.socialStats) {
          final stats? => LayoutBuilder(
            builder: (context, bounds) {
              final links = [
                _ProfileConnectionLink(
                  key: const ValueKey('profile-followers'),
                  title: context.l.followers,
                  count: stats.followerCount,
                  onTap: onOpenFollowers,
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
        actions: Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            FilledButton.tonalIcon(
              style: context.tonalActionStyle,
              onPressed: onEditProfile,
              icon: const Icon(Icons.edit_outlined),
              label: Text(context.l.editProfile),
            ),
            AvatarUploadControl(upload: onUploadAvatar),
          ],
        ),
      ),
      const SizedBox(height: Space.lg),
      const LanguageMatrixSection(userId: 'me', editable: true),
      const SizedBox(height: Space.lg),
      if (member.bio.trim().isNotEmpty) ...[
        Text(context.l.aboutMe, style: context.text.titleLarge),
        const SizedBox(height: Space.sm),
        Text(member.bio),
        const SizedBox(height: Space.lg),
      ],
      if (_needsConversationStarter) _ConversationStarterCard(onEditProfile),
      ProfileDetailsSummary(member.details),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.workspace_premium_outlined),
        title: Text(context.l.achievements),
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpenAchievements,
      ),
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
    super.key,
  });

  final String title;
  final int count;
  final VoidCallback onTap;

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
        Text('$count', style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(title),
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
