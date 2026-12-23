import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_appearance.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_surfaces.dart';

enum SettingsCategory {
  appearance,
  notifications,
  voice,
  activities,
  privacy,
  account,
}

extension SettingsCategoryPresentation on SettingsCategory {
  String title(BuildContext context) => switch (this) {
    SettingsCategory.appearance => context.l.appearance,
    SettingsCategory.notifications => context.l.alertPreferences,
    SettingsCategory.voice => context.l.settingsVoice,
    SettingsCategory.activities => context.l.settingsActivities,
    SettingsCategory.privacy => context.l.privacy,
    SettingsCategory.account => context.l.settingsAccount,
  };
  String summary(BuildContext context) => switch (this) {
    SettingsCategory.appearance => context.l.settingsAppearanceSummary,
    SettingsCategory.notifications => context.l.settingsNotificationsSummary,
    SettingsCategory.voice => context.l.settingsVoiceSummary,
    SettingsCategory.activities => context.l.settingsActivitiesSummary,
    SettingsCategory.privacy => context.l.settingsPrivacySummary,
    SettingsCategory.account => context.l.settingsAccountSummary,
  };
  IconData get icon => switch (this) {
    SettingsCategory.appearance => Icons.palette_outlined,
    SettingsCategory.notifications => Icons.notifications_outlined,
    SettingsCategory.voice => Icons.graphic_eq,
    SettingsCategory.activities => Icons.sports_esports_outlined,
    SettingsCategory.privacy => Icons.shield_outlined,
    SettingsCategory.account => Icons.person_outline,
  };
  Color tone(ColorScheme colors) => switch (this) {
    SettingsCategory.notifications => colors.secondaryContainer,
    SettingsCategory.voice ||
    SettingsCategory.privacy => colors.primaryContainer,
    _ => colors.tertiaryContainer,
  };
  Color ink(ColorScheme colors) => switch (this) {
    SettingsCategory.notifications => colors.onSecondaryContainer,
    SettingsCategory.voice ||
    SettingsCategory.privacy => colors.onPrimaryContainer,
    _ => colors.onTertiaryContainer,
  };
}

typedef AccountPreferenceUpdate = Future<void> Function({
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
});

class AccountPreferencesForm extends StatelessWidget {
  const AccountPreferencesForm({
    required this.preferences,
    required this.isSaving,
    required this.onUpdate,
    required this.onOpenBlocked,
    this.category,
    this.devicePush,
    this.quietHours,
    super.key,
  });

  final AccountPreferences preferences;
  final bool isSaving;
  final AccountPreferenceUpdate onUpdate;
  final VoidCallback onOpenBlocked;
  final SettingsCategory? category;
  final Widget? devicePush;
  final Widget? quietHours;

  @override
  Widget build(BuildContext context) => switch (category) {
    SettingsCategory.appearance => _appearance(),
    SettingsCategory.notifications => _buildNotificationSection(context),
    SettingsCategory.voice => _buildVoiceSection(context),
    SettingsCategory.activities => _buildActivitiesSection(context),
    SettingsCategory.privacy => _buildPrivacySection(context),
    SettingsCategory.account => const SizedBox.shrink(),
    null => _buildSections(context),
  };

  Widget _buildSections(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SettingsSection(
        key: const PageStorageKey('settings-appearance'),
        title: context.l.appearance,
        summary: appearanceSummary(
          context,
          preferences.theme,
          preferences.locale,
        ),
        icon: Icons.palette_outlined,
        tone: context.colors.tertiaryContainer,
        onTone: context.colors.onTertiaryContainer,
        shape: _topShape,
        children: [_appearance()],
      ),
      const SizedBox(height: Space.xxs),
      SettingsSection(
        key: const PageStorageKey('settings-notifications'),
        title: context.l.alertPreferences,
        summary: context.l.settingsNotificationsSummary,
        icon: Icons.notifications_outlined,
        tone: context.colors.secondaryContainer,
        onTone: context.colors.onSecondaryContainer,
        shape: SadaShapes.extraSmall,
        children: [_buildNotificationSection(context)],
      ),
      const SizedBox(height: Space.xxs),
      if (preferences.stageHandRaiseSound != null ||
          preferences.stageHandRaiseVibration != null) ...[
        _settingsExtra(
          context,
          SettingsCategory.voice,
          _buildVoiceSection(context),
        ),
        const SizedBox(height: Space.xxs),
      ],
      if (preferences.engagement != null) ...[
        _settingsExtra(
          context,
          SettingsCategory.activities,
          _buildActivitiesSection(context),
        ),
        const SizedBox(height: Space.xxs),
      ],
      SettingsSection(
        key: const PageStorageKey('settings-privacy'),
        title: context.l.privacy,
        summary: context.l.settingsPrivacySummary,
        icon: Icons.shield_outlined,
        tone: context.colors.primaryContainer,
        onTone: context.colors.onPrimaryContainer,
        shape: _bottomShape,
        children: [_buildPrivacySection(context)],
      ),
    ],
  );

  Widget _settingsExtra(
    BuildContext context,
    SettingsCategory category,
    Widget content,
  ) => SettingsSection(
    key: PageStorageKey('settings-${category.name}'),
    title: category.title(context),
    summary: category.summary(context),
    icon: category.icon,
    tone: category.tone(context.colors),
    onTone: category.ink(context.colors),
    shape: SadaShapes.extraSmall,
    children: [content],
  );

  Widget _buildVoiceSection(BuildContext context) {
    final l = context.l;
    final options = [
      (
        'stageHandRaiseSound',
        preferences.stageHandRaiseSound,
        l.settingsHandRaiseSound,
        l.settingsHandRaiseSoundSummary,
        Icons.volume_up_outlined,
      ),
      (
        'stageHandRaiseVibration',
        preferences.stageHandRaiseVibration,
        l.settingsHandRaiseVibration,
        l.settingsHandRaiseVibrationSummary,
        Icons.vibration,
      ),
    ];
    if (options.every((option) => option.$2 == null)) {
      return Text(l.settingsFeatureUnavailable);
    }
    return SettingsSurface(
      children: [
        for (final (key, value, label, summary, icon) in options)
          if (value != null)
            SettingsToggle(
              icon: icon,
              title: label,
              subtitle: summary,
              value: value,
              onChanged: isSaving
                  ? null
                  : (enabled) => onUpdate(notification: key, enabled: enabled),
            ),
      ],
    );
  }

  Widget _buildActivitiesSection(BuildContext context) {
    final l = context.l;
    final engagement = preferences.engagement;
    if (engagement == null) return Text(l.settingsFeatureUnavailable);
    final topics = engagement.preferredCategories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.sm,
      children: [
        SettingsSurface(
          children: [
            SettingsToggle(
              icon: Icons.tune,
              title: l.settingsActivityPersonalization,
              subtitle: l.settingsActivityPersonalizationSummary,
              value: engagement.personalizationEnabled,
              onChanged: isSaving
                  ? null
                  : (enabled) => onUpdate(personalizeActivities: enabled),
            ),
          ],
        ),
        if (engagement.personalizationEnabled)
          SettingsSurface(
            title: l.settingsFavoriteTopics,
            icon: Icons.favorite_border,
            accent: SadaAccent.lavender,
            children: [
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xxs,
                children: [
                  for (final (id, label) in [
                    ('science', l.activityTopicScience),
                    ('geography', l.activityTopicGeography),
                    ('history', l.activityTopicHistory),
                    ('tech', l.activityTopicTech),
                    ('film_tv', l.activityTopicFilm),
                    ('music', l.activityTopicMusic),
                    ('books_language', l.activityTopicBooks),
                    ('sports', l.activityTopicSports),
                    ('animals', l.activityTopicAnimals),
                    ('food', l.activityTopicFood),
                    ('daily_life', l.activityTopicDaily),
                    ('work_study', l.activityTopicWork),
                    ('relationships', l.activityTopicRelationships),
                    ('hobbies', l.activityTopicHobbies),
                    ('wellness', l.activityTopicWellness),
                  ])
                    FilterChip(
                      key: ValueKey('activity-topic-$id'),
                      label: Text(label),
                      labelStyle: topics.contains(id)
                          ? TextStyle(
                              color: context.colors.onTertiaryContainer,
                              fontWeight: FontWeight.w600,
                            )
                          : null,
                      selected: topics.contains(id),
                      selectedColor: context.colors.tertiaryContainer,
                      checkmarkColor: context.colors.onTertiaryContainer,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      visualDensity: VisualDensity.standard,
                      shape: topics.contains(id)
                          ? SadaShapes.pill
                          : SadaShapes.small,
                      showCheckmark: true,
                      chipAnimationStyle: settingsChipMotion(context),
                      onSelected: isSaving
                          ? null
                          : (selected) => onUpdate(
                              preferredActivityTopics: [
                                for (final topic in topics)
                                  if (topic != id) topic,
                                if (selected) id,
                              ],
                            ),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _appearance() => SettingsAppearance(
    theme: preferences.theme,
    locale: preferences.locale,
    onTheme: isSaving ? null : (mode) => onUpdate(theme: mode),
    onLocale: isSaving
        ? null
        : (locale) => onUpdate(language: locale!.languageCode),
  );

  String _messagingLabel(BuildContext context, MessagingPreference choice) =>
      switch (choice) {
        MessagingPreference.noOne => context.l.nobody,
        MessagingPreference.mutualFollowers =>
          context.l.settingsMutualFollowers,
        MessagingPreference.everyone => context.l.everyone,
      };

  Widget _buildMessagingPreference(
    BuildContext context,
    MessagingPreference value,
  ) => ExpansionTile(
    key: const PageStorageKey('settings-messaging-preference'),
    expansionAnimationStyle: SadaMotion.shouldReduceMotion(context)
        ? AnimationStyle.noAnimation
        : null,
    shape: SadaShapes.large,
    collapsedShape: SadaShapes.large,
    tilePadding: const EdgeInsets.symmetric(horizontal: Space.sm),
    leading: const Icon(Icons.chat_bubble_outline, size: 20),
    iconColor: context.colors.primary,
    title: Text(context.l.settingsMessagingAccess),
    subtitle: Text(
      context.l.settingsMessagingAccessStatus(_messagingLabel(context, value)),
    ),
    children: [
      RadioGroup<MessagingPreference>(
        groupValue: value,
        onChanged: (choice) {
          if (!isSaving && choice != null && choice != value) {
            onUpdate(messagingPreference: choice);
          }
        },
        child: Column(
          spacing: Space.xxs,
          children: [
            for (final choice in MessagingPreference.values)
              _choice(context, choice, value, _messagingLabel(context, choice)),
          ],
        ),
      ),
    ],
  );

  Widget _choice<T>(BuildContext context, T option, T selected, String label) =>
      SettingsSelection(
        selected: option == selected,
        child: RadioListTile<T>.adaptive(
          activeColor: context.colors.primary,
          useCupertinoCheckmarkStyle: true,
          value: option,
          enabled: !isSaving,
          title: Text(label),
          minTileHeight: Space.xxxxl,
          minLeadingWidth: Space.lg,
          horizontalTitleGap: Space.sm,
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
        ),
      );

  Widget _buildPrivacySection(BuildContext context) => Column(
    spacing: Space.sm,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SettingsSurface(
        title: context.l.roomInviteAccess,
        icon: Icons.group_add_outlined,
        accent: SadaAccent.ocean,
        children: [
          RadioGroup<RoomInvitePolicy>(
            groupValue: preferences.invitePolicy,
            onChanged: (policy) {
              if (!isSaving &&
                  policy != null &&
                  policy != preferences.invitePolicy) {
                onUpdate(invitePolicy: policy);
              }
            },
            child: Column(
              spacing: Space.xxs,
              children: [
                for (final (policy, label) in [
                  (RoomInvitePolicy.everyone, context.l.everyone),
                  (RoomInvitePolicy.following, context.l.peopleIFollow),
                  (RoomInvitePolicy.nobody, context.l.nobody),
                ])
                  _choice(context, policy, preferences.invitePolicy, label),
              ],
            ),
          ),
        ],
      ),
      SettingsSurface(
        children: [
          SettingsToggle(
            icon: Icons.visibility_outlined,
            title: context.l.showOnlineStatus,
            value: preferences.showOnlineStatus,
            onChanged: isSaving
                ? null
                : (value) => onUpdate(showOnlineStatus: value),
          ),
          if (preferences.showReadReceipts case final sharing?)
            SettingsToggle(
              icon: Icons.done_all,
              title: context.l.settingsReadReceipts,
              subtitle: context.l.settingsReadReceiptsSummary,
              value: sharing,
              onChanged: isSaving
                  ? null
                  : (value) => onUpdate(showReadReceipts: value),
            ),
          SettingsDestinationTile(
            icon: Icons.block,
            title: context.l.blockedPeople,
            onTap: onOpenBlocked,
          ),
        ],
      ),
      if (preferences.messagingPreference case final messaging?)
        SettingsSurface(
          children: [_buildMessagingPreference(context, messaging)],
        ),
    ],
  );

  Widget _buildNotificationSection(BuildContext context) => Column(
    spacing: Space.sm,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SettingsSurface(
        title: context.l.settingsMessagingAlerts,
        icon: Icons.forum_outlined,
        accent: SadaAccent.ocean,
        children: [
          SettingsToggle(
            icon: Icons.chat_bubble_outline,
            title: context.l.privateMessageAlerts,
            value: preferences.privateMessages,
            onChanged: isSaving
                ? null
                : (value) =>
                      onUpdate(notification: 'privateMessages', enabled: value),
          ),
          SettingsToggle(
            icon: Icons.mark_unread_chat_alt_outlined,
            title: context.l.messageRequestAlerts,
            subtitle: preferences.privateMessages
                ? null
                : context.l.messageRequestAlertsRequiresPrivate,
            value: preferences.messageRequests,
            onChanged: isSaving || !preferences.privateMessages
                ? null
                : (value) =>
                      onUpdate(notification: 'messageRequests', enabled: value),
          ),
        ],
      ),
      SettingsSurface(
        title: context.l.settingsRoomsPeopleAlerts,
        icon: Icons.graphic_eq,
        accent: SadaAccent.coral,
        children: [
          for (final (key, label, enabled, icon) in [
            (
              'hostWentLive',
              context.l.roomWentLiveAlerts,
              preferences.hostWentLive,
              Icons.podcasts,
            ),
            (
              'roomDirectInvite',
              context.l.roomInvitationAlerts,
              preferences.roomDirectInvite,
              Icons.headphones_outlined,
            ),
            (
              'commentMentions',
              context.l.mentionAlerts,
              preferences.commentMentions,
              Icons.alternate_email,
            ),
            (
              'commentReply',
              context.l.replyAlerts,
              preferences.commentReply,
              Icons.reply_outlined,
            ),
            (
              'newFollower',
              context.l.followerAlerts,
              preferences.newFollower,
              Icons.person_add_alt,
            ),
          ])
            SettingsToggle(
              icon: icon,
              title: label,
              subtitle:
                  key == 'roomDirectInvite' &&
                      preferences.invitePolicy == RoomInvitePolicy.nobody
                  ? context.l.settingsInvitationsInactive
                  : null,
              value: enabled,
              onChanged: isSaving
                  ? null
                  : (value) => onUpdate(notification: key, enabled: value),
            ),
        ],
      ),
      if (devicePush != null || quietHours != null)
        SettingsSurface(
          title: context.l.settingsAlertDelivery,
          icon: Icons.notifications_active_outlined,
          accent: SadaAccent.lavender,
          children: [?devicePush, ?quietHours],
        ),
    ],
  );
}

const _topShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(
    top: Radius.circular(Space.xl),
    bottom: Radius.circular(Space.xs),
  ),
);

const _bottomShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(
    top: Radius.circular(Space.xs),
    bottom: Radius.circular(Space.xl),
  ),
);

/// One connected Settings row. The platform tile owns expansion and semantics.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.summary,
    required this.icon,
    required this.tone,
    required this.onTone,
    required this.children,
    this.shape = SadaShapes.surface,
    super.key,
  });

  final String title;
  final String summary;
  final IconData icon;
  final Color tone;
  final Color onTone;
  final List<Widget> children;
  final ShapeBorder shape;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLow,
    shape: shape,
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      key: key,
      expansionAnimationStyle: SadaMotion.shouldReduceMotion(context)
          ? AnimationStyle.noAnimation
          : null,
      shape: shape,
      collapsedShape: shape,
      title: Text(title, style: context.text.titleMedium),
      subtitle: Text(
        summary,
        style: context.text.bodySmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
      minTileHeight: 64,
      leading: ExcludeSemantics(
        child: Container(
          width: 44,
          height: 44,
          decoration: ShapeDecoration(color: tone, shape: SadaShapes.large),
          child: Icon(icon, color: onTone),
        ),
      ),
      tilePadding: const EdgeInsets.symmetric(horizontal: Space.md),
      childrenPadding: const EdgeInsets.fromLTRB(
        Space.md,
        Space.xs,
        Space.md,
        Space.md,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
