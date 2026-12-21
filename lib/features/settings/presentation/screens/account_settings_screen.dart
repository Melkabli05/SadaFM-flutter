import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/public_resource_link.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/quiet_hours_sheet.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_appearance.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/device_push_tile.dart';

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
    if (!confirmed || !mounted) return;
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
        appBar: AppBar(title: Text(context.l.settings)),
        body: SafeArea(
          child: PageBody(
            children: [
              if (preferencesState.isLoading) const LinearProgressIndicator(),
              if (preferencesState.hasError)
                RequestFeedback(
                  preferencesState.error!,
                  () => ref.invalidate(accountPreferencesProvider),
                ),
              SettingsCategoryList(
                heading: context.l.settingsExperience,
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
                ],
                onOpen: (category) =>
                    context.push('/settings/${category.name}'),
              ),
              const SizedBox(height: Space.lg),
              SettingsCategoryList(
                heading: context.l.settingsYourAccount,
                categories: const [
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
      appBar: AppBar(
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(Space.xxs),
          child: saving
              ? const LinearProgressIndicator(minHeight: Space.xxs)
              : const SizedBox(height: Space.xxs),
        ),
        title: Text(
          category == SettingsCategory.notifications
              ? context.l.notificationSettings
              : category?.title(context) ?? context.l.settings,
        ),
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            if (category != SettingsCategory.account)
              preferencesState.when(
                loading: () => const LinearProgressIndicator(),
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
              const SizedBox(height: Space.lg),
              if (category == SettingsCategory.account)
                Card(
                  child: Column(
                    children: accountActions(context, preferencesState, voice),
                  ),
                )
              else
                SettingsSection(
                  key: const PageStorageKey('settings-account'),
                  title: context.l.settingsAccount,
                  summary: context.l.settingsAccountSummary,
                  icon: Icons.person_outline,
                  tone: context.colors.tertiaryContainer,
                  onTone: context.colors.onTertiaryContainer,
                  children: accountActions(context, preferencesState, voice),
                ),
              const SizedBox(height: Space.lg),
              const Card(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PublicResourceLink(PublicResource.privacy),
                    PublicResourceLink(PublicResource.about),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> accountActions(
    BuildContext context,
    AsyncValue<AccountPreferences> preferencesState,
    LiveVoice voice,
  ) => [
    if (preferencesState.hasValue)
      ListTile(
        leading: const Icon(Icons.settings_backup_restore),
        title: Text(context.l.restorePreferences),
        onTap: saving ? null : restorePreferences,
      ),
    if (!preferencesState.hasValue)
      ListTile(
        leading: const Icon(Icons.block),
        title: Text(context.l.blockedPeople),
        onTap: () => context.push('/blocks'),
      ),
    ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        if (voice.roomId == null && !voice.busy) {
          return FilledButton.tonal(
            onPressed: saving ? null : deleteAccount,
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.errorContainer,
              foregroundColor: context.colors.onErrorContainer,
            ),
            child: Text(context.l.deleteAccount),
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
    ),
  ];
}
