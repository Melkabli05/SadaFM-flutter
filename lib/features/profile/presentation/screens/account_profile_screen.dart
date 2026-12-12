import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/avatar_upload_control.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_editor_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class AccountProfileScreen extends ConsumerWidget {
  const AccountProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(memberProfileProvider).requireValue!;
    final voice = ref.watch(liveVoiceProvider);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.profile),
        actions: [
          IconButton(
            tooltip: context.l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            _ProfileIdentity(
              member: member,
              imageOrigin: imageOrigin,
              onUploadAvatar: (bytes, type) => ref
                  .read(memberProfileProvider.notifier)
                  .uploadAvatar(bytes, type),
            ),
            const SizedBox(height: 12),
            Text(member.name, style: context.text.headlineMedium),
            Text('@${member.username}'),
            if (member.bio.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(member.bio),
              ),
            ProfileDetailsSummary(member.details),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.edit_outlined),
                label: Text(context.l.editProfile),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => ProfileEditorSheet(member: member),
                ),
              ),
            ),
            const LanguageMatrixSection(userId: 'me', editable: true),
            for (final (icon, label, path) in [
              (Icons.people_outline, context.l.followers, '/followers'),
              (Icons.person_add_alt, context.l.following, '/following'),
              (
                Icons.workspace_premium_outlined,
                context.l.achievements,
                '/achievements',
              ),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(path),
              ),
            ListenableBuilder(
              listenable: voice,
              builder: (context, _) => _ProfileSessionAction(
                roomId: voice.roomId,
                onSignOut: () {
                  context.go('/rooms');
                  ref.read(sessionProvider.notifier).signOut();
                },
                onReturnToRoom: () => context.push('/room/${voice.roomId}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileIdentity extends StatelessWidget {
  const _ProfileIdentity({
    required this.member,
    required this.imageOrigin,
    required this.onUploadAvatar,
  });

  final MemberProfile member;
  final Uri? imageOrigin;
  final Future<void> Function(List<int> bytes, String contentType)
  onUploadAvatar;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PersonAvatar(
          member.name,
          radius: 36,
          imageUrl: member.avatarUrl,
          imageOrigin: imageOrigin,
        ),
        const SizedBox(height: 8),
        AvatarUploadControl(upload: onUploadAvatar),
      ],
    ),
  );
}

class _ProfileSessionAction extends StatelessWidget {
  const _ProfileSessionAction({
    required this.roomId,
    required this.onSignOut,
    required this.onReturnToRoom,
  });

  final String? roomId;
  final VoidCallback onSignOut;
  final VoidCallback onReturnToRoom;

  @override
  Widget build(BuildContext context) => roomId == null
      ? TextButton.icon(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout),
          label: Text(context.l.signOut),
        )
      : TextButton(
          onPressed: onReturnToRoom,
          child: Text(context.l.returnRoom),
        );
}
