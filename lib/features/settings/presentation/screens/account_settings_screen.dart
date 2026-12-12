import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';

class AccountSettingsScreen extends ConsumerStatefulWidget {
  const AccountSettingsScreen({super.key});
  @override
  ConsumerState<AccountSettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<AccountSettingsScreen> {
  bool saving = false;
  Object? error;
  Future<void> update({
    ThemeMode? theme,
    String? language,
    bool? showOnlineStatus,
    RoomInvitePolicy? invitePolicy,
    String? notification,
    bool? enabled,
  }) async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref
          .read(accountPreferencesProvider.notifier)
          .savePreferences(
            theme: theme,
            language: language,
            showOnlineStatus: showOnlineStatus,
            invitePolicy: invitePolicy,
            notification: notification,
            enabled: enabled,
          );
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> restorePreferences() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref.read(accountPreferencesProvider.notifier).resetPreferences();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l.preferencesRestored)));
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> deleteAccount() async {
    if (saving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l.deleteAccount),
        content: Text(context.l.deleteAccountPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
              foregroundColor: context.colors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l.deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final session = ref.read(sessionProvider.notifier);
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref.read(memberProfileProvider.notifier).deleteAccount();
      if (!mounted) return;
      context.go('/rooms');
      await session.signOut();
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final voice = ref.watch(liveVoiceProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l.settings)),
      body: SafeArea(
        child: PageBody(
          children: [
            ref
                .watch(accountPreferencesProvider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => RequestFeedback(
                    e,
                    () => ref.invalidate(accountPreferencesProvider),
                  ),
                  data: (preferences) => AccountPreferencesForm(
                    preferences: preferences,
                    isSaving: saving,
                    onUpdate: update,
                    onRestore: restorePreferences,
                  ),
                ),
            ListTile(
              leading: const Icon(Icons.block),
              title: Text(context.l.blockedPeople),
              onTap: () => context.push('/blocks'),
            ),
            const SizedBox(height: 24),
            ListenableBuilder(
              listenable: voice,
              builder: (context, _) {
                if (voice.roomId == null && !voice.busy) {
                  return TextButton.icon(
                    onPressed: saving ? null : deleteAccount,
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.error,
                    ),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: Text(context.l.deleteAccount),
                  );
                }
                return ListTile(
                  leading: Icon(
                    Icons.info_outline,
                    color: context.colors.error,
                  ),
                  title: Text(context.l.leaveRoomBeforeAccountDelete),
                  trailing: voice.roomId == null
                      ? null
                      : TextButton(
                          onPressed: () => context.push(
                            '/room/${Uri.encodeComponent(voice.roomId!)}',
                          ),
                          child: Text(context.l.returnRoom),
                        ),
                );
              },
            ),
            if (saving) const LinearProgressIndicator(),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(requestMessage(context, error!)),
              ),
          ],
        ),
      ),
    );
  }
}
