import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/avatar_upload_control.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_editor_sheet.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

void openProfileEditorSheet(BuildContext context) =>
    Navigator.restorablePush<void>(context, _profileEditorRoute);

@pragma('vm:entry-point')
Route<void> _profileEditorRoute(BuildContext context, Object? arguments) {
  final navigator = Navigator.of(context);
  final localizations = MaterialLocalizations.of(context);
  return ModalBottomSheetRoute<void>(
    builder: (_) => const _RestoredProfileEditor(),
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: navigator.context,
    ),
    barrierLabel: localizations.scrimLabel,
    barrierOnTapHint: localizations.scrimOnTapHint(
      localizations.bottomSheetLabel,
    ),
    modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
    isScrollControlled: true,
    useSafeArea: true,
  );
}

class _RestoredProfileEditor extends ConsumerWidget {
  const _RestoredProfileEditor();

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(memberProfileProvider)
      .when(
        data: (member) => member == null
            ? const SizedBox.shrink()
            : ProfileEditorSheet(member: member),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: RequestFeedback(
            error,
            () => ref.invalidate(memberProfileProvider),
          ),
        ),
      );
}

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
            MemberIdentityHeader(
              name: member.name,
              username: member.username,
              bio: member.bio,
              avatarUrl: member.avatarUrl,
              imageOrigin: imageOrigin,
              actions: Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  AvatarUploadControl(
                    upload: (bytes, type) => ref
                        .read(memberProfileProvider.notifier)
                        .uploadAvatar(bytes, type),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => openProfileEditorSheet(context),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(context.l.editProfile),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.xl),
            ProfileDetailsSummary(member.details),
            const SizedBox(height: Space.md),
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
