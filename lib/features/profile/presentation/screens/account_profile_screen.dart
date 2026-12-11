import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/avatar_upload_control.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class AccountProfileScreen extends ConsumerWidget {
  const AccountProfileScreen({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final member = ref.watch(memberProfileProvider).requireValue!;
    final voice = ref.watch(liveVoiceProvider);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    return Scaffold(
      appBar: AppBar(
        title: Text(c.l.profile),
        actions: [
          IconButton(
            tooltip: c.l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => c.push('/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            Align(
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
                  AvatarUploadControl(
                    upload: (bytes, type) => ref
                        .read(memberProfileProvider.notifier)
                        .uploadAvatar(bytes, type),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(member.name, style: c.text.headlineMedium),
            Text('@${member.username}'),
            if (member.bio.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(member.bio),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.edit_outlined),
                label: Text(c.l.editProfile),
                onPressed: () => showModalBottomSheet<void>(
                  context: c,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => _ProfileEditor(member),
                ),
              ),
            ),
            Text(c.l.languages, style: c.text.titleLarge),
            ListTile(
              leading: const Icon(Icons.record_voice_over_outlined),
              title: Text(languageLabel(c, member.nativeLanguage)),
              subtitle: Text(c.l.native),
            ),
            for (final lang in member.learning)
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(languageLabel(c, lang)),
                subtitle: Text(c.l.learning),
              ),
            if (languageCodes.any(
              (v) => v != member.nativeLanguage && !member.learning.contains(v),
            ))
              TextButton(
                onPressed: () async {
                  final code = await showModalBottomSheet<String>(
                    context: c,
                    useSafeArea: true,
                    builder: (ctx) => ListView(
                      shrinkWrap: true,
                      children: [
                        for (final lang in languageCodes.where(
                          (v) =>
                              v != member.nativeLanguage &&
                              !member.learning.contains(v),
                        ))
                          ListTile(
                            title: Text(languageLabel(ctx, lang)),
                            onTap: () => Navigator.pop(ctx, lang),
                          ),
                      ],
                    ),
                  );
                  if (code != null && c.mounted) {
                    try {
                      await ref
                          .read(memberProfileProvider.notifier)
                          .addLearning(code);
                    } catch (e) {
                      if (c.mounted) {
                        ScaffoldMessenger.of(c).showSnackBar(
                          SnackBar(content: Text(requestMessage(c, e))),
                        );
                      }
                    }
                  }
                },
                child: Text(c.l.addLanguage),
              ),
            for (final (icon, label, path) in [
              (Icons.people_outline, c.l.followers, '/followers'),
              (Icons.person_add_alt, c.l.following, '/following'),
              (
                Icons.workspace_premium_outlined,
                c.l.achievements,
                '/achievements',
              ),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => c.push(path),
              ),
            ListenableBuilder(
              listenable: voice,
              builder: (context, _) => voice.roomId == null
                  ? TextButton.icon(
                      onPressed: () {
                        c.go('/rooms');
                        ref.read(sessionProvider.notifier).signOut();
                      },
                      icon: const Icon(Icons.logout),
                      label: Text(c.l.signOut),
                    )
                  : TextButton(
                      onPressed: () => c.push('/room/${voice.roomId}'),
                      child: Text(c.l.returnRoom),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileEditor extends ConsumerStatefulWidget {
  const _ProfileEditor(this.member);
  final MemberProfile member;
  @override
  ConsumerState<_ProfileEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_ProfileEditor> {
  late final name = TextEditingController(text: widget.member.name),
      bio = TextEditingController(text: widget.member.bio);
  bool saving = false;
  Object? error;
  @override
  void dispose() {
    name.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || name.text.trim().isEmpty) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref
          .read(memberProfileProvider.notifier)
          .edit(name.text.trim(), bio.text.trim());
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(c.l.editProfile, style: c.text.headlineSmall),
          TextField(
            controller: name,
            maxLength: 50,
            enabled: !saving,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: c.l.displayName),
          ),
          TextField(
            controller: bio,
            maxLength: 300,
            maxLines: 3,
            enabled: !saving,
            decoration: InputDecoration(labelText: c.l.bio),
          ),
          if (error != null)
            Semantics(liveRegion: true, child: Text(requestMessage(c, error!))),
          FilledButton(
            onPressed: saving || name.text.trim().isEmpty ? null : save,
            child: Text(c.l.save),
          ),
        ],
      ),
    ),
  );
}
