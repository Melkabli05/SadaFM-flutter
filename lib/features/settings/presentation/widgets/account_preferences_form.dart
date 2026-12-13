import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

typedef AccountPreferenceUpdate = Future<void> Function({
  ThemeMode? theme,
  String? language,
  bool? showOnlineStatus,
  RoomInvitePolicy? invitePolicy,
  String? notification,
  bool? enabled,
});

class AccountPreferencesForm extends StatelessWidget {
  const AccountPreferencesForm({
    required this.preferences,
    required this.isSaving,
    required this.onUpdate,
    required this.onRestore,
    super.key,
  });

  final AccountPreferences preferences;
  final bool isSaving;
  final AccountPreferenceUpdate onUpdate;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildAppearanceSection(context),
      const SizedBox(height: 24),
      _buildLanguageSection(context),
      const SizedBox(height: 24),
      _buildPrivacySection(context),
      const SizedBox(height: 24),
      _buildNotificationSection(context),
      const SizedBox(height: 8),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: isSaving ? null : onRestore,
          icon: const Icon(Icons.settings_backup_restore),
          label: Text(context.l.restorePreferences),
        ),
      ),
    ],
  );

  Widget _buildAppearanceSection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l.appearance, style: context.text.titleLarge),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: Space.xs,
        children: [
          for (final (mode, label) in [
            (ThemeMode.system, context.l.system),
            (ThemeMode.light, context.l.light),
            (ThemeMode.dark, context.l.dark),
          ])
            ChoiceChip(
              label: Text(label),
              selected: preferences.theme == mode,
              onSelected: isSaving
                  ? null
                  : (selected) {
                      if (selected) onUpdate(theme: mode);
                    },
            ),
        ],
      ),
    ],
  );

  Widget _buildLanguageSection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l.language, style: context.text.titleLarge),
      Wrap(
        spacing: 8,
        runSpacing: Space.xs,
        children: [
          for (final (code, label) in [
            ('en', 'English'),
            ('fr', 'Français'),
            ('ar', 'العربية'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: preferences.locale.languageCode == code,
              onSelected: isSaving
                  ? null
                  : (selected) {
                      if (selected) onUpdate(language: code);
                    },
            ),
        ],
      ),
    ],
  );

  Widget _buildPrivacySection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l.privacy, style: context.text.titleLarge),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l.roomInviteAccess),
        trailing: DropdownButton<RoomInvitePolicy>(
          value: preferences.invitePolicy,
          onChanged: isSaving
              ? null
              : (policy) {
                  if (policy != null) onUpdate(invitePolicy: policy);
                },
          items: [
            for (final (policy, label) in [
              (RoomInvitePolicy.everyone, context.l.everyone),
              (RoomInvitePolicy.following, context.l.peopleIFollow),
              (RoomInvitePolicy.nobody, context.l.nobody),
            ])
              DropdownMenuItem(value: policy, child: Text(label)),
          ],
        ),
      ),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l.showOnlineStatus),
        value: preferences.showOnlineStatus,
        onChanged: isSaving
            ? null
            : (value) => onUpdate(showOnlineStatus: value),
      ),
    ],
  );

  Widget _buildNotificationSection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l.alertPreferences, style: context.text.titleLarge),
      for (final (key, label, enabled) in [
        (
          'hostWentLive',
          context.l.roomWentLiveAlerts,
          preferences.hostWentLive,
        ),
        (
          'roomDirectInvite',
          context.l.roomInvitationAlerts,
          preferences.roomDirectInvite,
        ),
        (
          'commentMentions',
          context.l.mentionAlerts,
          preferences.commentMentions,
        ),
        ('newFollower', context.l.followerAlerts, preferences.newFollower),
      ])
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          value: enabled,
          onChanged: isSaving
              ? null
              : (value) => onUpdate(notification: key, enabled: value),
        ),
    ],
  );
}
