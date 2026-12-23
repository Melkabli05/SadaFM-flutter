import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSheetRoute;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/account_profile_screen.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_editor_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _deviceTimezoneChannel = MethodChannel('sadafm/device_timezone');

const _profile = MemberProfile(
  'me',
  'Me',
  'me',
  'en',
  [],
  '',
  null,
  details: ProfileDetails(
    interests: [
      'MUSIC',
      'FILM_TV',
      'BOOKS',
      'SPORT',
      'FOOTBALL',
      'RUNNING',
      'COOKING',
      'TRAVEL',
    ],
  ),
);

void main() {
  testWidgets(
    'production profile sheet restores its open draft',
    (tester) async {
      _TestMemberProfileController.savedDetails = null;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            memberProfileProvider.overrideWith(
              _TestMemberProfileController.new,
            ),
          ],
          child: MaterialApp(
            restorationScopeId: 'app',
            theme: SadaTheme.light.copyWith(platform: defaultTargetPlatform),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => openProfileEditorSheet(context),
                    child: const Text('Open profile editor'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open profile editor'));
      await tester.pumpAndSettle();

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(
          ModalRoute.of(tester.element(find.byType(ProfileEditorSheet))),
          isA<CupertinoSheetRoute>(),
        );
        expect(find.text('Cancel'), findsOneWidget);
      }
      final pinnedSave = find.byKey(const ValueKey('profile-editor-save'));
      expect(pinnedSave.hitTestable(), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(pinnedSave.hitTestable(), findsOneWidget);
      expect(tester.getBottomRight(pinnedSave).dy, lessThan(564));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(1), 'Draft name');
      await tester.enterText(find.byType(TextField).at(2), 'Draft biography');
      await tester.tap(find.text('Conversation preferences'));
      await tester.pumpAndSettle();
      final music = find.widgetWithText(FilterChip, 'Music');
      await tester.ensureVisible(music);
      await tester.tap(music);
      await tester.pumpAndSettle();
      final work = find.widgetWithText(FilterChip, 'Work');
      await tester.ensureVisible(work);
      await tester.tap(work);
      await tester.pumpAndSettle();

      await tester.restartAndRestore();
      await tester.pumpAndSettle();
      expect(find.byType(ProfileEditorSheet), findsOneWidget);
      await tester.tap(find.text('Conversation preferences'));
      await tester.pumpAndSettle();

      final fields = tester.widgetList<TextField>(find.byType(TextField));
      expect(fields.elementAt(1).controller!.text, 'Draft name');
      expect(fields.elementAt(2).controller!.text, 'Draft biography');
      expect(tester.widget<FilterChip>(music).selected, isFalse);
      expect(tester.widget<FilterChip>(work).selected, isTrue);
      expect(tester.takeException(), isNull);

      final save = find.widgetWithText(FilledButton, 'Save');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        _TestMemberProfileController.savedDetails!.interests,
        isNot(contains('MUSIC')),
      );
      expect(_TestMemberProfileController.savedDetails!.learningObjectives, [
        'WORK',
      ]);
      expect(find.byType(ProfileEditorSheet), findsNothing);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  test(
    'profile detail response preserves matching fields and reason values',
    () {
      final profile = MemberProfile.fromJson({
        'id': 'member',
        'displayName': 'Hana',
        'username': 'hana',
        'nativeLanguage': 'fr',
        'learningLanguages': [],
        'interests': ['MUSIC', 'BOOKS'],
        'learningObjectives': ['TRAVEL'],
        'availability': [
          {'dayOfWeek': 6, 'slot': 'EVENING'},
        ],
        'timezone': 'Africa/Casablanca',
        'createdAt': '2024-06-11T00:00:00Z',
        'socialStats': {
          'followerCount': 7,
          'followingCount': 3,
          'followedByMe': false,
          'followsMe': false,
        },
        'matchExplanation': {
          'score': 95,
          'reasons': [
            {
              'code': 'SHARED_INTERESTS',
              'values': ['MUSIC', 'BOOKS'],
            },
          ],
        },
      });

      expect(profile.details.interests, ['MUSIC', 'BOOKS']);
      expect(profile.details.learningObjectives, ['TRAVEL']);
      expect(profile.details.availability.single, (
        dayOfWeek: 6,
        slot: 'EVENING',
      ));
      expect(profile.details.timezone, 'Africa/Casablanca');
      expect(profile.createdAt, DateTime.utc(2024, 6, 11));
      expect(profile.socialStats?.followerCount, 7);
      expect(profile.socialStats?.followingCount, 3);
      expect(profile.matchExplanation?.reasons.single.values, [
        'MUSIC',
        'BOOKS',
      ]);
    },
  );

  test('older profile responses safely omit optional profile details', () {
    final profile = MemberProfile.fromJson({
      'id': 'member',
      'displayName': 'Hana',
      'username': 'hana',
      'nativeLanguage': 'fr',
      'learningLanguages': [],
      'socialStats': {'followedByMe': false, 'followsMe': false},
    });

    expect(profile.details.interests, isEmpty);
    expect(profile.details.learningObjectives, isEmpty);
    expect(profile.details.availability, isEmpty);
    expect(profile.details.timezone, isNull);
    expect(profile.createdAt, isNull);
    expect(profile.socialStats, isNull);
  });

  test('profile mutations retain metadata omitted by update responses', () {
    final previous = MemberProfile.fromJson({
      'id': 'member',
      'displayName': 'Hana',
      'username': 'hana',
      'nativeLanguage': 'fr',
      'learningLanguages': [],
      'createdAt': '2024-06-11T00:00:00Z',
      'socialStats': {
        'followerCount': 7,
        'followingCount': 3,
        'followedByMe': false,
        'followsMe': false,
      },
    });
    final updated = MemberProfile.fromJson({
      'id': 'member',
      'displayName': 'Hana',
      'username': 'hana',
      'nativeLanguage': 'fr',
      'learningLanguages': [],
      'bio': 'Practising Spanish',
    }).withPreservedSummaryFrom(previous);

    expect(updated.bio, 'Practising Spanish');
    expect(updated.createdAt, previous.createdAt);
    expect(updated.socialStats?.followerCount, 7);
    expect(updated.socialStats?.followingCount, 3);
  });

  test('people summaries preserve server match explanation codes', () {
    final summary = MemberSummary.fromJson({
      'id': 'member',
      'displayName': 'Hana',
      'username': 'hana',
      'nativeLanguage': 'fr',
      'followedByMe': false,
      'matchExplanation': {
        'score': 95,
        'reasons': [
          {
            'code': 'NATIVE_TARGET_MATCH',
            'values': ['fr'],
          },
        ],
      },
    });

    expect(
      summary.matchExplanation?.reasons.single.code,
      'NATIVE_TARGET_MATCH',
    );
  });

  testWidgets('match reasons are localized without exposing the score', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MatchReasonLabel(
            MatchReason('SHARED_INTERESTS', ['MUSIC', 'BOOKS']),
          ),
        ),
      ),
    );

    expect(
      find.text('Vous aimez tous les deux musique et livres'),
      findsOneWidget,
    );
    expect(find.text('95'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile summary renders public details and their timezone', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: ProfileDetailsSummary(
            ProfileDetails(
              interests: ['MUSIC'],
              learningObjectives: ['TRAVEL'],
              availability: [(dayOfWeek: 1, slot: 'EVENING')],
              timezone: 'Africa/Casablanca',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Conversation'), findsOneWidget);
    expect(find.text('Let’s talk about'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Music'), findsOneWidget);
    expect(
      find.text('Learning goals · Travel', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Mon'), findsOneWidget);
    final monday = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('profile-weekday-1')),
    );
    final tuesday = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('profile-weekday-2')),
    );
    expect(monday.decoration, isNot(tuesday.decoration));
    expect(find.textContaining('Africa/Casablanca'), findsOneWidget);
    expect(find.byKey(const ValueKey('weekly-availability-1')), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('profile-view-weekly-availability')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byKey(const ValueKey('weekly-availability-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('weekly-availability-2')), findsNothing);
    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Weekly availability'), findsOneWidget);
    expect(find.text('6:00 PM – 11:00 PM'), findsOneWidget);
    expect(
      find.text('Availability times use Africa/Casablanca'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test(
    'profile edit writes replacement details and can clear timezone',
    () async {
      late http.Request request;
      final client = MockClient((value) async {
        request = value;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final api = ApiClient(
        origin: Uri.https('service.test'),
        client: client,
        accessToken: () async => 'token',
      );

      await ProfileApi(api).edit(
        'Hana',
        'Hello',
        details: const ProfileDetails(
          interests: ['MUSIC'],
          learningObjectives: [],
          availability: [(dayOfWeek: 1, slot: 'EVENING')],
        ),
      );

      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/users/me');
      expect(jsonDecode(request.body), {
        'displayName': 'Hana',
        'bio': 'Hello',
        'interests': ['MUSIC'],
        'learningObjectives': [],
        'availability': [
          {'dayOfWeek': 1, 'slot': 'EVENING'},
        ],
        'timezone': '',
      });
    },
  );

  testWidgets('weekly availability fits short RTL dark mode at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final schedule = ProfileDetails(
      availability: [
        for (var i = 1; i <= 7; i++)
          for (final slot in ['EVENING', 'MORNING']) (dayOfWeek: i, slot: slot),
      ],
      timezone: 'Africa/Casablanca',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.dark,
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(2),
            alwaysUse24HourFormat: true,
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(child: ProfileDetailsSummary(schedule)),
        ),
      ),
    );
    final open = find.byKey(const ValueKey('profile-view-weekly-availability'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(find.text('التوفر الأسبوعي'), findsOneWidget);
    final first = find.byKey(const ValueKey('weekly-availability-1'));
    final last = find.byKey(const ValueKey('weekly-availability-7'));
    expect(first, findsOneWidget);
    final scroll = find.descendant(
      of: sheet,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(last, 160, scrollable: scroll);
    expect(last.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets(
    'profile details editor respects limits and saves in Arabic RTL',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 760);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            _deviceTimezoneChannel,
            (call) async => 'Africa/Casablanca',
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_deviceTimezoneChannel, null),
      );
      _TestMemberProfileController.savedDetails = null;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            memberProfileProvider.overrideWith(
              _TestMemberProfileController.new,
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => ProfileEditorSheet(member: _profile),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final preferences = find.text('تفضيلات المحادثة');
      await tester.ensureVisible(preferences);
      await tester.tap(preferences.hitTestable());
      await tester.pumpAndSettle();

      final technology = find.widgetWithText(FilterChip, 'التقنية');
      await tester.ensureVisible(technology);
      expect(tester.widget<FilterChip>(technology).onSelected, isNull);
      final music = find.widgetWithText(FilterChip, 'الموسيقى');
      await tester.ensureVisible(music);
      await tester.tap(music);
      await tester.pump();
      await tester.ensureVisible(technology);
      expect(tester.widget<FilterChip>(technology).onSelected, isNotNull);
      await tester.tap(technology);
      await tester.pump();

      final work = find.widgetWithText(FilterChip, 'العمل');
      await tester.ensureVisible(work);
      await tester.tap(work);
      await tester.pump();
      final weekly = find.text('التوفر الأسبوعي');
      await tester.ensureVisible(weekly);
      await tester.tap(weekly.hitTestable());
      await tester.pumpAndSettle();
      final weekdays = find.widgetWithText(ChoiceChip, 'أمسيات أيام الأسبوع');
      await tester.ensureVisible(weekdays);
      await tester.tap(weekdays);
      await tester.pump();
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'حفظ'));
      await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
      await tester.pumpAndSettle();

      final saved = _TestMemberProfileController.savedDetails!;
      expect(saved.interests, contains('TECHNOLOGY'));
      expect(saved.interests, isNot(contains('MUSIC')));
      expect(saved.learningObjectives, ['WORK']);
      expect(saved.availability, hasLength(5));
      expect(saved.availability, contains((dayOfWeek: 5, slot: 'EVENING')));
      expect(saved.timezone, 'Africa/Casablanca');
      expect(tester.takeException(), isNull);
    },
  );
}

class _TestMemberProfileController extends MemberProfileController {
  static ProfileDetails? savedDetails;

  @override
  Future<MemberProfile?> build() async => _profile;

  @override
  Future<void> edit(
    String name,
    String bio, {
    String? username,
    ProfileDetails? details,
  }) async {
    savedDetails = details;
  }
}
