import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/public_resource_link.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/quiet_hours_sheet.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_appearance.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_index.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/device_push_tile.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_surfaces.dart';

class AccountSettingsScreen extends ConsumerStatefulWidget {
  const AccountSettingsScreen({this.category, super.key});

  final SettingsCategory? category;

  @override
  ConsumerState<AccountSettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<AccountSettingsScreen> {
  bool saving = false;

  void showFailure(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
  }

  Future<void> update({
    ThemeMode? theme,
    String? language,
    bool? showOnlineStatus,
    bool? showReadReceipts,
    RoomInvitePolicy? invitePolicy,
    MessagingPreference? messagingPreference,
    String? notification,
    bool? enabled,
    bool? personalizeActivities,
    List<String>? preferredActivityTopics,
  }) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await ref
          .read(accountPreferencesProvider.notifier)
          .savePreferences(
            theme: theme,
            language: language,
            showOnlineStatus: showOnlineStatus,
            showReadReceipts: showReadReceipts,
            invitePolicy: invitePolicy,
            messagingPreference: messagingPreference,
            notification: notification,
            enabled: enabled,
            personalizeActivities: personalizeActivities,
            preferredActivityTopics: preferredActivityTopics,
          );
    } catch (e) {
      showFailure(e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> restorePreferences() async {
    if (saving) return;
    final confirmed = await confirmAction(
      context,
      context.l.restorePreferences,
      description: context.l.restorePreferencesConfirm,
      action: context.l.restorePreferencesAction,
    );
    if (!confirmed || !mounted || saving) return;
    setState(() => saving = true);
    try {
      await ref.read(accountPreferencesProvider.notifier).resetPreferences();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l.preferencesRestored)));
      }
    } catch (e) {
      showFailure(e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> deleteAccount() async {
    if (saving) return;
    final confirmed = await confirmAction(
      context,
      context.l.deleteAccount,
      description: context.l.deleteAccountPrompt,
      action: context.l.deleteAccount,
      isDestructive: true,
    );
    if (!confirmed || !mounted || saving) return;
    // The room may have become active while the confirmation was visible.
    final voice = ref.read(liveVoiceProvider);
    if (voice.roomId != null || voice.busy) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l.leaveRoomBeforeAccountDelete)),
      );
      return;
    }
    final session = ref.read(sessionProvider.notifier);
    setState(() => saving = true);
    try {
      await ref.read(memberProfileProvider.notifier).deleteAccount();
      if (!mounted) return;
      context.go('/rooms');
      await session.signOut(accountDeleted: true);
    } catch (e) {
      showFailure(e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final compactIndex =
        category == null &&
        SadaLayout.windowMode(context) == SadaWindowMode.compact;
    final preferencesState = ref.watch(accountPreferencesProvider);
    if (compactIndex) {
      final preferences = preferencesState.asData?.value;
      return Scaffold(
        appBar: settingsAppBar(context, title: context.l.settings),
        body: SafeArea(
          child: PageBody(
            children: [
              if (preferencesState.isLoading) const LinearProgressIndicator(),
              if (preferencesState.hasError)
                RequestFeedback(
                  preferencesState.error!,
                  () => ref.invalidate(accountPreferencesProvider),
                ),
              SettingsIndex(
                appearance: preferences == null
                    ? null
                    : appearanceSummary(
                        context,
                        preferences.theme,
                        preferences.locale,
                      ),
                categories: [
                  SettingsCategory.appearance,
                  SettingsCategory.notifications,
                  if (preferences?.stageHandRaiseSound != null ||
                      preferences?.stageHandRaiseVibration != null)
                    SettingsCategory.voice,
                  if (preferences?.engagement != null)
                    SettingsCategory.activities,
                  SettingsCategory.privacy,
                  SettingsCategory.account,
                ],
                onOpen: (category) =>
                    context.push('/settings/${category.name}'),
              ),
            ],
          ),
        ),
      );
    }
    final voice = category == null || category == SettingsCategory.account
        ? ref.watch(liveVoiceProvider)
        : null;
    return Scaffold(
      appBar: settingsAppBar(
        context,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(Space.xxs),
          child: saving
              ? SadaMotion.shouldReduceMotion(context)
                    ? Semantics(
                        liveRegion: true,
                        label: context.l.loading,
                        child: SizedBox(
                          height: Space.xxs,
                          width: double.infinity,
                          child: ColoredBox(color: context.colors.primary),
                        ),
                      )
                    : LinearProgressIndicator(
                        minHeight: Space.xxs,
                        semanticsLabel: context.l.loading,
                      )
              : const SizedBox(height: Space.xxs),
        ),
        title: category == SettingsCategory.notifications
            ? context.l.notificationSettings
            : category?.title(context) ?? context.l.settings,
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            if (category != SettingsCategory.account)
              preferencesState.when(
                loading: () => const Center(
                  child: SadaLoadingIndicator(
                    showLabel: true,
                    expressive: true,
                  ),
                ),
                error: (e, _) => RequestFeedback(
                  e,
                  () => ref.invalidate(accountPreferencesProvider),
                ),
                data: (preferences) => AccountPreferencesForm(
                  preferences: preferences,
                  isSaving: saving || preferencesState.isLoading,
                  category: category,
                  onUpdate: update,
                  onOpenBlocked: () => context.push('/blocks'),
                  devicePush: const DevicePushTile(),
                  quietHours: QuietHoursTile(
                    value: preferences.quietHours,
                    enabled: !saving && !preferencesState.isLoading,
                  ),
                ),
              ),
            if (voice != null) ...[
              if (category == SettingsCategory.account)
                SettingsSurface(
                  children: accountActions(context, preferencesState),
                )
              else ...[
                const SizedBox(height: Space.lg),
                SettingsSection(
                  key: const PageStorageKey('settings-account'),
                  title: context.l.settingsAccount,
                  summary: context.l.settingsAccountSummary,
                  icon: Icons.person_outline,
                  tone: context.colors.tertiaryContainer,
                  onTone: context.colors.onTertiaryContainer,
                  children: accountActions(context, preferencesState),
                ),
              ],
              const SizedBox(height: Space.sm),
              const SettingsSurface(
                children: [
                  PublicResourceLink(PublicResource.privacy),
                  PublicResourceLink(PublicResource.about),
                ],
              ),
              const SizedBox(height: Space.lg),
              SettingsSurface(children: [_accountDeletion(voice)]),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> accountActions(
    BuildContext context,
    AsyncValue<AccountPreferences> preferencesState,
  ) => [
    if (preferencesState.hasValue)
      SettingsDestinationTile(
        icon: Icons.settings_backup_restore,
        title: context.l.restorePreferences,
        trailing: null,
        onTap: saving ? null : restorePreferences,
      )
    else
      SettingsDestinationTile(
        icon: Icons.block,
        title: context.l.blockedPeople,
        onTap: () => context.push('/blocks'),
      ),
  ];

  Widget _accountDeletion(LiveVoice voice) => ListenableBuilder(
    listenable: voice,
    builder: (context, _) {
      if (voice.roomId == null && !voice.busy) {
        return SettingsDestinationTile(
          icon: Icons.delete_outline,
          title: context.l.deleteAccount,
          trailing: null,
          destructive: true,
          onTap: saving ? null : deleteAccount,
        );
      }
      return ListTile(
        leading: Icon(Icons.info_outline, color: context.colors.error),
        title: Text(context.l.leaveRoomBeforeAccountDelete),
        subtitle: voice.roomId == null
            ? null
            : Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => context.push(
                    '/room/${Uri.encodeComponent(voice.roomId!)}',
                  ),
                  child: Text(context.l.returnRoom),
                ),
              ),
      );
    },
  );
}
