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

  testWidgets('responsive setting state respects reduced motion', (
    tester,
  ) async {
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
    final surface = find
        .descendant(
          of: find.byType(SettingsSelection),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    expect(tester.widget<AnimatedContainer>(surface).duration, SadaMotion.fast);
    await tester.tap(find.text('Vibration'));
    expect(requested, isTrue);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );

    await show(reduceMotion: true, saved: true);
    expect(tester.widget<AnimatedContainer>(surface).duration, Duration.zero);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
  });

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
