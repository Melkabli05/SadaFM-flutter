import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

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
    super.key,
  });

  final MemberSummary member;
  final Uri imageOrigin;
  final bool isMatchCard;
  final bool showLiveNotifications;
  final bool isBusy;
  final VoidCallback onOpenProfile;
  final VoidCallback onToggleFollow;
  final VoidCallback onOpenLiveNotifications;
  final VoidCallback onBlock;
  final VoidCallback onJoinRoom;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      member.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final identity = Text(
      '@${member.username} · ${languageLabel(context, member.language)}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    if (!isMatchCard) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: PersonAvatar(
          member.name,
          imageUrl: member.avatarUrl,
          imageOrigin: imageOrigin,
        ),
        title: title,
        subtitle: identity,
        onTap: onOpenProfile,
        trailing: _actions(context),
      );
    }

    final matchReason = member.matchExplanation?.reasons;
    return Card(
      color: context.colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: PersonAvatar(
                member.name,
                imageUrl: member.avatarUrl,
                imageOrigin: imageOrigin,
              ),
              title: title,
              subtitle: identity,
              onTap: onOpenProfile,
              trailing: _actions(context),
            ),
            const SizedBox(height: Space.md),
            _LanguageSummary(
              icon: Icons.record_voice_over_outlined,
              label: context.l.theySpeak,
              languages: member.nativeLanguages,
            ),
            if (member.learningLanguages.isNotEmpty) ...[
              const SizedBox(height: Space.xs),
              _LanguageSummary(
                icon: Icons.translate_outlined,
                label: context.l.theyAreLearning,
                languages: member.learningLanguages,
              ),
            ],
            if (matchReason != null && matchReason.isNotEmpty)
              MatchReasonLabel(matchReason.first),
            if (member.liveRoomId != null) ...[
              const SizedBox(height: Space.xs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onJoinRoom,
                  icon: const Icon(Icons.headphones_outlined),
                  label: Text(context.l.joinLiveRoom),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _actions(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (showLiveNotifications)
        IconButton(
          tooltip: context.l.liveNotifications,
          onPressed: isBusy ? null : onOpenLiveNotifications,
          icon: const Icon(Icons.notifications_active_outlined),
        ),
      IconButton.filledTonal(
        tooltip: member.following ? context.l.unfollow : context.l.follow,
        onPressed: isBusy ? null : onToggleFollow,
        icon: isBusy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                member.following
                    ? Icons.person_remove_outlined
                    : Icons.person_add_alt_outlined,
              ),
      ),
      PopupMenuButton<String>(
        tooltip: context.l.moreActions,
        enabled: !isBusy,
        onSelected: (value) {
          if (value == 'block') onBlock();
        },
        itemBuilder: (context) => [
          PopupMenuItem(value: 'block', child: Text(context.l.block)),
        ],
      ),
    ],
  );
}

class _LanguageSummary extends StatelessWidget {
  const _LanguageSummary({
    required this.icon,
    required this.label,
    required this.languages,
  });

  final IconData icon;
  final String label;
  final List<String> languages;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
      const SizedBox(width: Space.sm),
      Expanded(
        child: Text.rich(
          TextSpan(
            style: context.text.bodyMedium,
            children: [
              TextSpan(
                text: '$label · ',
                style: TextStyle(color: context.colors.onSurfaceVariant),
              ),
              TextSpan(
                text: languages
                    .map((code) => languageLabel(context, code))
                    .join(', '),
              ),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}
