import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/avatar_upload_control.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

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
            const LanguageMatrixSection(userId: 'me', editable: true),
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
  static final _usernamePattern = RegExp(r'^[a-z0-9_.]{3,30}$');

  late final name = TextEditingController(text: widget.member.name);
  late final bio = TextEditingController(text: widget.member.bio);
  late final username = TextEditingController(text: widget.member.username);
  Timer? usernameTimer;
  var usernameRevision = 0;
  var usernameStatus = _UsernameStatus.unchanged;
  bool saving = false;
  Object? error;

  bool get usernameChanged => username.text.trim() != widget.member.username;

  bool get canSave =>
      !saving &&
      name.text.trim().isNotEmpty &&
      (!usernameChanged || usernameStatus == _UsernameStatus.available);

  @override
  void dispose() {
    usernameTimer?.cancel();
    name.dispose();
    bio.dispose();
    username.dispose();
    super.dispose();
  }

  void checkUsername(String value) {
    usernameTimer?.cancel();
    final revision = ++usernameRevision;
    final candidate = value.trim();
    final nextStatus = candidate == widget.member.username
        ? _UsernameStatus.unchanged
        : _usernamePattern.hasMatch(candidate)
        ? _UsernameStatus.checking
        : _UsernameStatus.invalid;
    setState(() {
      usernameStatus = nextStatus;
      error = null;
    });
    if (nextStatus != _UsernameStatus.checking) return;
    usernameTimer = Timer(
      const Duration(milliseconds: 350),
      () => _loadUsernameAvailability(candidate, revision),
    );
  }

  Future<void> _loadUsernameAvailability(String candidate, int revision) async {
    var status = _UsernameStatus.failed;
    try {
      final available = await ProfileApi(ref.read(userClientProvider))
          .isUsernameAvailable(candidate);
      status = available ? _UsernameStatus.available : _UsernameStatus.taken;
    } catch (_) {
      // Keep profile editing available while clearly requiring a successful check.
    }
    if (!mounted ||
        revision != usernameRevision ||
        username.text.trim() != candidate) {
      return;
    }
    setState(() => usernameStatus = status);
  }

  Future<void> save() async {
    if (!canSave) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref
          .read(memberProfileProvider.notifier)
          .edit(
            name.text.trim(),
            bio.text.trim(),
            username: usernameChanged ? username.text.trim() : null,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        final message = switch (e) {
          ApiFailure(
            problemType: 'urn:SadaFM:user:problem:username-change-too-soon',
          ) =>
            context.l.usernameChangeTooSoon,
          ApiFailure(problemType: 'urn:SadaFM:user:problem:username-taken') =>
            context.l.usernameTaken,
          _ => null,
        };
        setState(() => error = message ?? e);
      }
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
            key: const ValueKey('profile-username'),
            controller: username,
            maxLength: 30,
            enabled: !saving,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            inputFormatters: [
              TextInputFormatter.withFunction((oldValue, newValue) {
                final text = newValue.text.toLowerCase();
                return newValue.copyWith(
                  text: text,
                  selection: newValue.selection,
                );
              }),
            ],
            onChanged: checkUsername,
            decoration: InputDecoration(
              labelText: c.l.username,
              prefixText: '@',
              helperText: switch (usernameStatus) {
                _UsernameStatus.unchanged => c.l.usernameFormatHint,
                _UsernameStatus.invalid => c.l.usernameInvalid,
                _UsernameStatus.checking => c.l.usernameChecking,
                _UsernameStatus.available => c.l.usernameAvailable,
                _UsernameStatus.taken => c.l.usernameTaken,
                _UsernameStatus.failed => c.l.usernameCheckFailed,
              },
              helperMaxLines: 2,
              suffixIcon: switch (usernameStatus) {
                _UsernameStatus.checking => const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                _UsernameStatus.failed => IconButton(
                  tooltip: c.l.tryAgain,
                  onPressed: () => checkUsername(username.text),
                  icon: const Icon(Icons.refresh),
                ),
                _ => null,
              },
            ),
          ),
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
            Semantics(
              liveRegion: true,
              child: Text(
                error is String ? error! as String : requestMessage(c, error!),
              ),
            ),
          FilledButton(onPressed: canSave ? save : null, child: Text(c.l.save)),
          if (saving) const LinearProgressIndicator(),
        ],
      ),
    ),
  );
}

enum _UsernameStatus { unchanged, invalid, checking, available, taken, failed }
