import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoNavigationBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/connections/presentation/screens/connections_screen.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/screens/account_settings_screen.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_surfaces.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_appearance.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _RetryPreferences extends AccountPreferenceController {
  int attempts = 0;

  @override
  Future<AccountPreferences> build() async {
    if (++attempts == 1) throw Exception('offline');
    return AccountPreferences.fromJson({
      'theme': 'DARK',
      'uiLanguage': 'fr',
      'notifications': {'stageHandRaiseVibration': true},
    }, null);
  }
}

void main() {
  test('reply alerts inherit mentions only until set independently', () {
    final base = {'theme': 'LIGHT', 'uiLanguage': 'en'};
    expect(
      AccountPreferences.fromJson({
        ...base,
        'notifications': {'commentMentions': false},
      }, null).commentReply,
      isFalse,
    );
    expect(
      AccountPreferences.fromJson({
        ...base,
        'notifications': {'commentMentions': false, 'commentReply': true},
      }, null).commentReply,
      isTrue,
    );
  });

  testWidgets('notification preferences use native independent switch rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final updates = <Object?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AccountPreferencesForm(
              category: SettingsCategory.notifications,
              preferences: AccountPreferences.fromJson({
                'theme': 'LIGHT',
                'uiLanguage': 'en',
                'notifications': {
                  'privateMessages': true,
                  'commentReply': false,
                },
              }, null),
              isSaving: false,
              onUpdate: ({
                theme,
                language,
                showOnlineStatus,
                showReadReceipts,
                invitePolicy,
                messagingPreference,
                notification,
                enabled,
                personalizeActivities,
                preferredActivityTopics,
              }) async => updates.addAll([notification, enabled]),
              onOpenBlocked: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNWidgets(2));
    expect(find.byType(SettingsSelection), findsNothing);
    expect(find.byType(SwitchListTile), findsNWidgets(7));
    final replies = find.widgetWithText(
      SwitchListTile,
      'Replies to your comments',
    );
    await tester.ensureVisible(replies);
    expect(tester.getSize(replies).height, greaterThanOrEqualTo(48));
    expect(tester.widget<SwitchListTile>(replies).value, isFalse);
    await tester.tap(replies);
    expect(updates, ['commentReply', true]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'native switch keeps only its confirmed state under reduced motion',
    (tester) async {
      var requested = false;
      Future<void> show({required bool reduceMotion, required bool saved}) =>
          tester.pumpWidget(
            MaterialApp(
              theme: SadaTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduceMotion),
                child: child!,
              ),
              home: Scaffold(
                body: SettingsToggle(
                  icon: Icons.vibration,
                  title: 'Vibration',
                  value: saved,
                  onChanged: (value) => requested = value,
                ),
              ),
            ),
          );

      await show(reduceMotion: false, saved: false);
      expect(find.byType(SettingsSelection), findsNothing);
      final tile = find.byType(SwitchListTile);
      expect(tester.widget<SwitchListTile>(tile).value, isFalse);
      await tester.tap(find.text('Vibration'));
      expect(requested, isTrue);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );

      await show(reduceMotion: true, saved: true);
      expect(find.byType(SettingsSelection), findsNothing);
      expect(
        tester.widget<SwitchListTile>(tile).thumbIcon?.resolve({
          WidgetState.selected,
        }),
        isA<Icon>(),
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
    },
  );

  testWidgets(
    'iOS Settings use native navigation and adaptive choices at large RTL text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final changes = <Object?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(
            Brightness.light,
            platform: TargetPlatform.iOS,
            highContrast: true,
          ),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              highContrast: true,
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              appBar: settingsAppBar(context, title: 'المظهر'),
              body: SingleChildScrollView(
                child: SettingsAppearance(
                  theme: ThemeMode.light,
                  locale: const Locale('ar'),
                  allowSystemLocale: true,
                  onTheme: changes.add,
                  onLocale: changes.add,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoNavigationBar), findsOneWidget);
      final dark = find.byKey(const ValueKey('theme-dark'));
      expect(tester.widget(dark), isA<RadioListTile<ThemeMode>>());
      expect(tester.getSize(dark).height, greaterThanOrEqualTo(48));
      await tester.tap(dark);
      final english = find.byKey(const ValueKey('settings-language-en'));
      await tester.ensureVisible(english);
      await tester.tap(english);
      expect(changes, [ThemeMode.dark, const Locale('en')]);
      final selected = find.byType(SettingsSelection).first;
      final animation = find
          .descendant(of: selected, matching: find.byType(AnimatedContainer))
          .first;
      expect(
        tester.widget<AnimatedContainer>(animation).duration,
        Duration.zero,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'iOS preferences use native switches and preserve disabled state',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(
            Brightness.light,
            platform: TargetPlatform.iOS,
          ),
          home: const Scaffold(
            body: SettingsToggle(
              title: 'Request alerts',
              icon: Icons.notifications_outlined,
              value: true,
              subtitle: 'Enable messages first',
              onChanged: null,
            ),
          ),
        ),
      );
      expect(find.byType(Switch), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      expect(find.byType(SettingsSelection), findsNothing);
    },
  );

  testWidgets(
    'activity chips use checked expressive selection and preserve confirmed choices',
    (tester) async {
      final requested = <List<String>?>[];
      final prefs = AccountPreferences.fromJson({
        'theme': 'LIGHT',
        'uiLanguage': 'en',
        'engagement': {
          'personalizationEnabled': true,
          'preferredCategories': ['science'],
        },
      }, null);
      Future<void> show(bool saving) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AccountPreferencesForm(
                  category: SettingsCategory.activities,
                  preferences: prefs,
                  isSaving: saving,
                  onUpdate: ({
                    theme,
                    language,
                    showOnlineStatus,
                    showReadReceipts,
                    invitePolicy,
                    messagingPreference,
                    notification,
                    enabled,
                    personalizeActivities,
                    preferredActivityTopics,
                  }) async => requested.add(preferredActivityTopics),
                  onOpenBlocked: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(false);
      final science = find.byKey(const ValueKey('activity-topic-science'));
      final music = find.byKey(const ValueKey('activity-topic-music'));
      expect(tester.widget<FilterChip>(science).selected, isTrue);
      expect(tester.widget<FilterChip>(science).showCheckmark, isTrue);
      expect(tester.widget<FilterChip>(science).shape, SadaShapes.pill);
      expect(tester.widget<FilterChip>(music).shape, SadaShapes.small);
      await tester.ensureVisible(music);
      await tester.tap(music);
      expect(requested.single, ['science', 'music']);
      await show(true);
      expect(tester.widget<FilterChip>(science).selected, isTrue);
      expect(tester.widget<FilterChip>(music).selected, isFalse);
      expect(tester.widget<FilterChip>(music).onSelected, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('offline Settings shows real controls and saved appearance', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SadaApp.preview(),
      ),
    );
    await tester.pumpAndSettle();
    router.go('/settings');
    await tester.pumpAndSettle();
    final appearance = find.byKey(
      const ValueKey('settings-category-appearance'),
    );
    final privacy = find.byKey(const ValueKey('settings-category-privacy'));
    expect(find.text('Light · English'), findsOneWidget);
    expect(
      find.descendant(of: privacy, matching: find.text('Blocked people')),
      findsOneWidget,
    );
    for (final category in [
      'notifications',
      'voice',
      'activities',
      'account',
    ]) {
      expect(find.byKey(ValueKey('settings-category-$category')), findsNothing);
    }
    expect(
      tester.getTopLeft(appearance).dy,
      lessThan(tester.getTopLeft(privacy).dy),
    );
    await tester.tap(appearance);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Dark · English'), findsOneWidget);
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blocked people'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ConnectionsScreen>(find.byType(ConnectionsScreen))
          .blockedOnly,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'compact settings can retry and show saved appearance and available categories',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountPreferencesProvider.overrideWith(_RetryPreferences.new),
          ],
          child: MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AccountSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RequestFeedback), findsOneWidget);
      expect(
        find.byKey(const ValueKey('settings-category-voice')),
        findsNothing,
      );
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.byType(RequestFeedback), findsNothing);
      expect(find.text('Dark · Français'), findsOneWidget);
      expect(find.text('Experience'), findsOneWidget);
      expect(find.text('Your account'), findsOneWidget);
      final appearance = find.byKey(
        const ValueKey('settings-category-appearance'),
      );
      final notifications = find.byKey(
        const ValueKey('settings-category-notifications'),
      );
      expect(
        tester.getTopLeft(appearance).dy,
        lessThan(tester.getTopLeft(notifications).dy),
      );
      expect(
        find.byKey(const ValueKey('settings-category-voice')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('settings-category-activities')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Settings sections keep theme, switch and blocked-person callbacks',
    (tester) async {
      final updates = <Object?>[];
      var openBlocked = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AccountPreferencesForm(
                preferences: AccountPreferences.fromJson({
                  'theme': 'LIGHT',
                  'uiLanguage': 'en',
                }, null),
                isSaving: false,
                onUpdate:
                    ({
                      theme,
                      language,
                      showOnlineStatus,
                      showReadReceipts,
                      invitePolicy,
                      messagingPreference,
                      personalizeActivities,
                      preferredActivityTopics,
                      notification,
                      enabled,
                    }) async {
                      updates.add(theme ?? notification);
                      if (enabled != null) updates.add(enabled);
                    },
                onOpenBlocked: () => openBlocked = true,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SettingsSection), findsNWidgets(3));
      expect(find.text('Dark'), findsNothing);

      Future<void> open(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await open(find.text('Appearance'));
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      await open(find.byKey(const ValueKey('theme-light')));
      await open(find.text('English'));
      expect(updates, isEmpty);
      await open(find.text('Dark'));
      await open(find.text('Appearance'));
      await open(find.text('Notifications'));
      expect(find.byType(SwitchListTile), findsNWidgets(7));
      expect(find.text('Messaging'), findsOneWidget);
      expect(find.text('Rooms & people'), findsOneWidget);
      await open(find.text('Rooms you follow go live'));
      await open(find.text('Message request alerts'));
      await open(find.text('Replies to your comments'));
      await open(find.text('Private message alerts'));
      await open(find.text('Notifications'));
      await open(find.text('Privacy & safety'));
      expect(find.text('Who can message you'), findsNothing);
      await open(find.text('Blocked people'));
      expect(updates, [
        ThemeMode.dark,
        'hostWentLive',
        false,
        'messageRequests',
        false,
        'commentReply',
        false,
        'privateMessages',
        false,
      ]);
      expect(openBlocked, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'message alert controls respect master setting in Arabic at 320 dp',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final updates = <Object?>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.dark,
          highContrastDarkTheme: SadaTheme.highContrastDark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.8),
              highContrast: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: AccountPreferencesForm(
                preferences: AccountPreferences.fromJson({
                  'theme': 'DARK',
                  'uiLanguage': 'ar',
                  'privacy': {'allowRoomInvites': 'NOBODY'},
                  'notifications': {
                    'privateMessages': false,
                    'messageRequests': true,
                  },
                }, null),
                isSaving: false,
                onUpdate:
                    ({
                      theme,
                      language,
                      showOnlineStatus,
                      showReadReceipts,
                      invitePolicy,
                      messagingPreference,
                      personalizeActivities,
                      preferredActivityTopics,
                      notification,
                      enabled,
                    }) async {
                      updates.add(notification);
                      updates.add(enabled);
                    },
                onOpenBlocked: () {},
              ),
            ),
          ),
        ),
      );
      final section = find
          .byKey(const PageStorageKey('settings-notifications'))
          .first;
      await tester.ensureVisible(section);
      await tester.tap(section);
      await tester.pumpAndSettle();
      final request = find.ancestor(
        of: find.text('تنبيهات طلبات المراسلة'),
        matching: find.byType(SwitchListTile),
      );
      await tester.ensureVisible(request);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(request).value, isTrue);
      expect(tester.widget<SwitchListTile>(request).onChanged, isNull);
      expect(find.text('فعّل تنبيهات الرسائل الخاصة أولاً.'), findsOneWidget);
      final master = find.text('تنبيهات الرسائل الخاصة');
      await tester.ensureVisible(master);
      await tester.tap(master);
      await tester.pumpAndSettle();
      expect(updates, ['privateMessages', true]);
      final invites = find.ancestor(
        of: find.text('دعوات الغرف'),
        matching: find.byType(SwitchListTile),
      );
      await tester.ensureVisible(invites);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(invites).value, isTrue);
      expect(tester.widget<SwitchListTile>(invites).onChanged, isNotNull);
      expect(
        find.text(
          'لن تصلك هذه التنبيهات ما دامت دعوات الغرف مضبوطة على «لا أحد».',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
