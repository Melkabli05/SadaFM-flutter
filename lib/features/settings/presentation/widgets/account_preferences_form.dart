import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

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

/// Index rows correspond to web mobile settings navigation.
class SettingsCategoryList extends StatelessWidget {
  const SettingsCategoryList({
    required this.categories,
    required this.onOpen,
    super.key,
  });
  final List<SettingsCategory> categories;
  final ValueChanged<SettingsCategory> onOpen;
  @override
  Widget build(BuildContext context) => Column(
    spacing: 3,
    children: [
      for (final (index, category) in categories.indexed)
        Material(
          color: context.colors.surfaceContainerLow,
          shape: categories.length == 1
              ? SadaShapes.surface
              : index == 0
              ? _topShape
              : index == categories.length - 1
              ? _bottomShape
              : SadaShapes.extraSmall,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: ValueKey('settings-category-${category.name}'),
            contentPadding: const EdgeInsets.symmetric(horizontal: Space.md),
            minTileHeight: 72,
            leading: Container(
              width: 44,
              height: 44,
              decoration: ShapeDecoration(
                color: category.tone(context.colors),
                shape: SadaShapes.large,
              ),
              child: Icon(category.icon, color: category.ink(context.colors)),
            ),
            title: Text(
              category.title(context),
              style: context.text.titleMedium,
            ),
            subtitle: Text(
              category.summary(context),
              style: context.text.bodySmall,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => onOpen(category),
          ),
        ),
    ],
  );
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
    SettingsCategory.appearance => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAppearanceSection(context),
        const SizedBox(height: Space.lg),
        _buildLanguageSection(context),
      ],
    ),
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
        summary: context.l.settingsAppearanceSummary,
        icon: Icons.palette_outlined,
        tone: context.colors.tertiaryContainer,
        onTone: context.colors.onTertiaryContainer,
        shape: _topShape,
        children: [
          _buildAppearanceSection(context),
          const SizedBox(height: Space.lg),
          _buildLanguageSection(context),
        ],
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
      ),
      (
        'stageHandRaiseVibration',
        preferences.stageHandRaiseVibration,
        l.settingsHandRaiseVibration,
        l.settingsHandRaiseVibrationSummary,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (options.every((option) => option.$2 == null))
          Text(l.settingsFeatureUnavailable),
        for (final (key, value, label, summary) in options)
          if (value != null)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(label),
              subtitle: Text(summary),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l.settingsActivityPersonalization),
          subtitle: Text(l.settingsActivityPersonalizationSummary),
          value: engagement.personalizationEnabled,
          onChanged: isSaving
              ? null
              : (enabled) => onUpdate(personalizeActivities: enabled),
        ),
        if (engagement.personalizationEnabled) ...[
          const Divider(),
          _groupTitle(context, l.settingsFavoriteTopics),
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
            CheckboxListTile.adaptive(
              key: ValueKey('activity-topic-$id'),
              contentPadding: EdgeInsets.zero,
              title: Text(label),
              value: topics.contains(id),
              onChanged: isSaving
                  ? null
                  : (selected) => onUpdate(
                      preferredActivityTopics: [
                        for (final topic in topics)
                          if (topic != id) topic,
                        if (selected == true) id,
                      ],
                    ),
            ),
        ],
      ],
    );
  }

  Widget _buildAppearanceSection(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = Space.xs;
      final preferredWidth = (constraints.maxWidth - 2 * gap) / 3;
      final minimumWidth = MediaQuery.textScalerOf(context).scale(80);
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (mode, label, icon) in [
            (ThemeMode.system, context.l.system, Icons.settings_brightness),
            (ThemeMode.light, context.l.light, Icons.light_mode),
            (ThemeMode.dark, context.l.dark, Icons.dark_mode),
          ])
            SizedBox(
              width: preferredWidth < minimumWidth
                  ? constraints.maxWidth
                  : preferredWidth,
              child: Semantics(
                selected: preferences.theme == mode,
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 100),
                    padding: const EdgeInsets.all(Space.sm),
                    shape: preferences.theme == mode
                        ? SadaShapes.expressiveSurface
                        : SadaShapes.large,
                    backgroundColor: preferences.theme == mode
                        ? context.colors.primaryContainer
                        : context.colors.surfaceContainerLow,
                    foregroundColor: preferences.theme == mode
                        ? context.colors.onPrimaryContainer
                        : context.colors.onSurface,
                  ),
                  onPressed: isSaving
                      ? null
                      : () {
                          if (preferences.theme != mode) onUpdate(theme: mode);
                        },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        alignment: AlignmentDirectional.topEnd,
                        children: [
                          _ThemeSample(mode),
                          if (preferences.theme == mode)
                            const Icon(Icons.check_circle_outline, size: 16),
                        ],
                      ),
                      const SizedBox(height: Space.xs),
                      Icon(icon, size: 18),
                      Text(label, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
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
    tilePadding: EdgeInsets.zero,
    title: Text(context.l.settingsFutureMessaging),
    subtitle: Text(
      context.l.settingsFutureMessagingStatus(_messagingLabel(context, value)),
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
          children: [
            for (final choice in MessagingPreference.values)
              RadioListTile<MessagingPreference>.adaptive(
                value: choice,
                title: Text(_messagingLabel(context, choice)),
                enabled: !isSaving,
                minTileHeight: Space.xxxxl,
                contentPadding: EdgeInsets.zero,
              ),
          ],
        ),
      ),
    ],
  );

  Widget _buildPrivacySection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (preferences.messagingPreference case final messaging?) ...[
        _buildMessagingPreference(context, messaging),
        const Divider(),
      ],
      _groupTitle(context, context.l.roomInviteAccess),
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
          children: [
            for (final (policy, label) in [
              (RoomInvitePolicy.everyone, context.l.everyone),
              (RoomInvitePolicy.following, context.l.peopleIFollow),
              (RoomInvitePolicy.nobody, context.l.nobody),
            ])
              RadioListTile<RoomInvitePolicy>.adaptive(
                value: policy,
                enabled: !isSaving,
                title: Text(label),
                minTileHeight: Space.xxxxl,
                contentPadding: EdgeInsets.zero,
              ),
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
      if (preferences.showReadReceipts case final sharing?)
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l.settingsReadReceipts),
          subtitle: Text(context.l.settingsReadReceiptsSummary),
          value: sharing,
          onChanged: isSaving
              ? null
              : (value) => onUpdate(showReadReceipts: value),
        ),
      ListTile(
        leading: const Icon(Icons.block),
        title: Text(context.l.blockedPeople),
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpenBlocked,
      ),
    ],
  );

  Widget _buildNotificationSection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _groupTitle(context, context.l.settingsMessagingAlerts),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l.privateMessageAlerts),
        value: preferences.privateMessages,
        onChanged: isSaving
            ? null
            : (value) =>
                  onUpdate(notification: 'privateMessages', enabled: value),
      ),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l.messageRequestAlerts),
        subtitle: preferences.privateMessages
            ? null
            : Text(context.l.messageRequestAlertsRequiresPrivate),
        value: preferences.messageRequests,
        onChanged: isSaving || !preferences.privateMessages
            ? null
            : (value) =>
                  onUpdate(notification: 'messageRequests', enabled: value),
      ),
      const Divider(),
      _groupTitle(context, context.l.settingsRoomsPeopleAlerts),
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
          subtitle:
              key == 'roomDirectInvite' &&
                  preferences.invitePolicy == RoomInvitePolicy.nobody
              ? Text(context.l.settingsInvitationsInactive)
              : null,
          value: enabled,
          onChanged: isSaving
              ? null
              : (value) => onUpdate(notification: key, enabled: value),
        ),
      if (devicePush != null || quietHours != null) ...[
        const Divider(),
        _groupTitle(context, context.l.settingsAlertDelivery),
        ?devicePush,
        ?quietHours,
      ],
    ],
  );
}

Widget _groupTitle(BuildContext context, String label) => Padding(
  padding: const EdgeInsets.only(top: Space.sm, bottom: Space.xs),
  child: Semantics(
    header: true,
    child: Text(label, style: context.text.titleSmall),
  ),
);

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
      shape: shape,
      collapsedShape: shape,
      title: Text(title, style: context.text.titleMedium),
      subtitle: Text(
        summary,
        style: context.text.bodySmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
      minTileHeight: 72,
      leading: Container(
        width: 44,
        height: 44,
        decoration: ShapeDecoration(color: tone, shape: SadaShapes.large),
        child: Icon(icon, color: onTone),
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

class _ThemeSample extends StatelessWidget {
  const _ThemeSample(this.mode);

  final ThemeMode mode;

  @override
  Widget build(BuildContext context) {
    final light = SadaTheme.light.colorScheme;
    final dark = SadaTheme.dark.colorScheme;
    final colors = mode == ThemeMode.dark ? dark : light;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 96),
        child: AspectRatio(
          aspectRatio: 2,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Space.xs),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                gradient: mode == ThemeMode.system
                    ? LinearGradient(
                        colors: [light.surface, dark.surface],
                        stops: const [0.5, 0.5],
                      )
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.xs),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _bar(colors.primary.withValues(alpha: 0.56)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(flex: 2, child: _bar(colors.primary)),
                        const SizedBox(width: 3),
                        Expanded(
                          child: _bar(colors.primary.withValues(alpha: 0.30)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(Color color) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(SadaRadii.indicator),
    ),
    child: const SizedBox(height: 3),
  );
}
