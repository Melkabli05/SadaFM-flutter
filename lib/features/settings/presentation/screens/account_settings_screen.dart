import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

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

  Future<bool> _accountWasDeleted(ProfileApi api) async {
    try {
      await api.me();
      return false;
    } on ApiFailure catch (failure) {
      return failure.status == 404 &&
          failure.problemType == 'urn:SadaFM:user:problem:user-not-found';
    } catch (_) {
      return false;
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
      final api = ProfileApi(ref.read(userClientProvider));
      try {
        await api.deleteMe();
      } catch (failure) {
        if (!await _accountWasDeleted(api)) rethrow;
      }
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
                  data: (p) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l.appearance,
                        style: context.text.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (mode, label) in [
                            (ThemeMode.system, context.l.system),
                            (ThemeMode.light, context.l.light),
                            (ThemeMode.dark, context.l.dark),
                          ])
                            ChoiceChip(
                              label: Text(label),
                              selected: p.theme == mode,
                              onSelected: saving
                                  ? null
                                  : (v) {
                                      if (v) update(theme: mode);
                                    },
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(context.l.language, style: context.text.titleLarge),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (code, label) in [
                            ('en', 'English'),
                            ('fr', 'Français'),
                            ('ar', 'العربية'),
                          ])
                            ChoiceChip(
                              label: Text(label),
                              selected: p.locale.languageCode == code,
                              onSelected: saving
                                  ? null
                                  : (v) {
                                      if (v) update(language: code);
                                    },
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(context.l.privacy, style: context.text.titleLarge),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.l.roomInviteAccess),
                        trailing: DropdownButton<RoomInvitePolicy>(
                          value: p.invitePolicy,
                          onChanged: saving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    update(invitePolicy: value);
                                  }
                                },
                          items: [
                            for (final (policy, label) in [
                              (RoomInvitePolicy.everyone, context.l.everyone),
                              (
                                RoomInvitePolicy.following,
                                context.l.peopleIFollow,
                              ),
                              (RoomInvitePolicy.nobody, context.l.nobody),
                            ])
                              DropdownMenuItem(
                                value: policy,
                                child: Text(label),
                              ),
                          ],
                        ),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.l.showOnlineStatus),
                        value: p.showOnlineStatus,
                        onChanged: saving
                            ? null
                            : (value) => update(showOnlineStatus: value),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        context.l.alertPreferences,
                        style: context.text.titleLarge,
                      ),
                      for (final (key, label, value) in [
                        (
                          'hostWentLive',
                          context.l.roomWentLiveAlerts,
                          p.hostWentLive,
                        ),
                        (
                          'roomDirectInvite',
                          context.l.roomInvitationAlerts,
                          p.roomDirectInvite,
                        ),
                        (
                          'commentMentions',
                          context.l.mentionAlerts,
                          p.commentMentions,
                        ),
                        (
                          'newFollower',
                          context.l.followerAlerts,
                          p.newFollower,
                        ),
                      ])
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(label),
                          value: value,
                          onChanged: saving
                              ? null
                              : (enabled) =>
                                    update(notification: key, enabled: enabled),
                        ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: saving ? null : restorePreferences,
                          icon: const Icon(Icons.settings_backup_restore),
                          label: Text(context.l.restorePreferences),
                        ),
                      ),
                    ],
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
