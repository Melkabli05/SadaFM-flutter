import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoNavigationBar, CupertinoSheetRoute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_creation.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/onboarding_form.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class RecordingProfile extends MemberProfileController {
  final attempts = <ProfileCreation>[];

  @override
  Future<MemberProfile?> build() async => null;

  @override
  Future<bool> create(
    ProfileCreation draft, {
    ({List<int> bytes, String contentType})? avatar,
  }) async {
    attempts.add(draft);
    if (attempts.length == 1) throw StateError('network unavailable');
    return true;
  }
}

void main() {
  testWidgets('country opens a searchable sheet above the phone keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingForm(),
        ),
      ),
    );
    final trigger = find.byKey(const ValueKey('onboarding-country'));
    final search = find.byKey(const ValueKey('onboarding-country-search'));
    await tester.ensureVisible(trigger);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.enterText(search, 'المغرب');
    await tester.pumpAndSettle();
    final option = find.byKey(const ValueKey('onboarding-country-option-MA'));
    expect(option.hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(option).dy, lessThanOrEqualTo(360));
    await tester.tap(option);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'Morocco'), findsOneWidget);
    await tester.ensureVisible(trigger);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('onboarding-country-option-unset')),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'No country'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'iOS onboarding adapts search, proficiency and Back without losing the draft',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.build(
              Brightness.light,
              platform: TargetPlatform.iOS,
            ),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const OnboardingForm(),
          ),
        ),
      );
      final progress = find.byKey(const ValueKey('onboarding-progress'));
      expect(find.byType(CupertinoNavigationBar), findsOneWidget);
      expect(
        tester.widget<LinearProgressIndicator>(progress).value,
        closeTo(1 / 3, 0.001),
      );
      final name = find.byKey(const ValueKey('onboarding-name'));
      await tester.enterText(name, 'Salma');
      await tester.tap(find.byKey(const ValueKey('onboarding-gender-FEMALE')));
      final country = find.byKey(const ValueKey('onboarding-country'));
      await tester.ensureVisible(country);
      await tester.tap(country);
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('onboarding-country-search'));
      expect(
        ModalRoute.of(tester.element(search)),
        isA<CupertinoSheetRoute<String>>(),
      );
      expect(find.text('Close'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.enterText(search, 'Morocco');
      await tester.pumpAndSettle();
      final morocco = find.byKey(
        const ValueKey('onboarding-country-option-MA'),
      );
      expect(morocco.hitTestable(), findsOneWidget);
      await tester.tap(morocco);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final primary = find.byKey(const ValueKey('onboarding-primary'));
      await tester.tap(primary);
      await tester.pumpAndSettle();
      expect(tester.getSize(primary).height, greaterThanOrEqualTo(56));
      expect(
        tester.widget<LinearProgressIndicator>(progress).value,
        closeTo(2 / 3, 0.001),
      );
      Future<void> pick(Key key, String query, String code) async {
        await tester.ensureVisible(find.byKey(key));
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
        final search = find.byKey(const ValueKey('language-picker-search'));
        expect(
          ModalRoute.of(tester.element(search)),
          isA<CupertinoSheetRoute<String>>(),
        );
        await tester.enterText(search, query);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('language-option-$code')));
        await tester.pumpAndSettle();
      }

      await pick(const ValueKey('onboarding-native'), 'French', 'fr');
      await pick(const ValueKey('onboarding-add-learning'), 'English', 'en');
      final learning = find.byKey(const ValueKey('onboarding-learning-en'));
      await tester.tap(learning);
      await tester.pumpAndSettle();
      final level = find.byKey(
        const ValueKey('profile-language-choice-INTERMEDIATE'),
      );
      expect(
        ModalRoute.of(tester.element(level)),
        isA<CupertinoSheetRoute<String>>(),
      );
      await tester.tap(level);
      await tester.pumpAndSettle();
      expect(find.text('Intermediate'), findsOneWidget);
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(name).controller!.text, 'Salma');
      expect(find.text('Morocco'), findsOneWidget);
      await tester.tap(primary);
      await tester.pumpAndSettle();
      expect(find.text('Intermediate'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'onboarding adapts its panes and footer without losing the form on resize',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.build(
              Brightness.light,
              platform: TargetPlatform.android,
            ),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const OnboardingForm(),
          ),
        ),
      );
      final header = find.byKey(const ValueKey('onboarding-step-header'));
      final content = find.byKey(const ValueKey('onboarding-step-content'));
      final overview = find.byKey(const ValueKey('onboarding-step-overview'));
      final name = find.byKey(const ValueKey('onboarding-name'));
      final primary = find.byKey(const ValueKey('onboarding-primary'));
      expect(overview, findsOneWidget);
      expect(
        tester.getRect(header).right,
        lessThan(tester.getRect(content).left),
      );
      expect(
        tester.getRect(primary).right,
        closeTo(tester.getRect(content).right, 1),
      );
      expect(tester.getSize(content).width, lessThanOrEqualTo(560));
      expect(tester.getSize(primary).width, lessThanOrEqualTo(280));
      expect(
        tester.getRect(primary).top,
        greaterThan(tester.getRect(content).bottom),
      );
      await tester.enterText(name, 'Salma');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Female'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(primary.hitTestable(), findsOneWidget);
      expect(tester.getRect(primary).bottom, lessThanOrEqualTo(448));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      expect(
        tester.getRect(header).bottom,
        lessThan(tester.getRect(content).top),
      );
      expect(tester.widget<TextFormField>(name).controller!.text, 'Salma');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Female'))
            .selected,
        isTrue,
      );
      expect(primary.hitTestable(), findsOneWidget);
      await tester.tap(primary);
      await tester.pumpAndSettle();
      expect(find.text('Your languages'), findsOneWidget);
      tester.view.physicalSize = const Size(900, 600);
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      expect(
        tester.getRect(header).right,
        lessThan(tester.getRect(content).left),
      );
      expect(primary.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact 200% Arabic layout keeps Continue above the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SadaTheme.highContrastLight.copyWith(
            platform: TargetPlatform.android,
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
          home: const OnboardingForm(),
        ),
      ),
    );
    final name = find.byKey(const ValueKey('onboarding-name'));
    final primary = find.byKey(const ValueKey('onboarding-primary'));
    await tester.ensureVisible(name);
    await tester.enterText(name, 'سلمى');
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    await tester.pumpAndSettle();
    await tester.ensureVisible(name);
    expect(primary.hitTestable(), findsOneWidget);
    expect(tester.getRect(primary).bottom, lessThanOrEqualTo(348));
    expect(tester.getSize(primary).height, greaterThanOrEqualTo(56));
    expect(tester.widget<TextFormField>(name).controller!.text, 'سلمى');
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    final gender = find.byType(ChoiceChip).first;
    await tester.ensureVisible(gender);
    await tester.tap(gender);
    await tester.tap(primary);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('onboarding-native')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic onboarding fits a narrow phone at large text sizes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingForm(),
        ),
      ),
    );
    final field = find.byKey(const ValueKey('onboarding-name'));
    final primary = find.byKey(const ValueKey('onboarding-primary'));
    expect(Directionality.of(tester.element(field)), TextDirection.rtl);
    await tester.enterText(field, 'سلمى');
    final gender = find.byType(ChoiceChip).first;
    await tester.ensureVisible(gender);
    await tester.tap(gender);
    await tester.pumpAndSettle();
    await tester.tap(primary);
    await tester.pumpAndSettle();
    final language = find.byKey(const ValueKey('onboarding-native'));
    expect(language.hitTestable(), findsOneWidget);
    expect(tester.getSize(language).height, greaterThanOrEqualTo(48));
    expect(primary.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('required fields, two learning languages, Back and retry', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final profile = RecordingProfile();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [memberProfileProvider.overrideWith(() => profile)],
        child: Consumer(
          builder: (context, ref, _) {
            // The production app and router watch the member throughout onboarding.
            ref.watch(memberProfileProvider);
            return MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const OnboardingForm(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final primary = find.byKey(const ValueKey('onboarding-primary'));
    await tester.tap(primary);
    await tester.pumpAndSettle();
    expect(find.text('About you'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Name is required'), findsOneWidget);

    final name = find.byKey(const ValueKey('onboarding-name'));
    await tester.enterText(name, 'Salma');
    final female = find.widgetWithText(ChoiceChip, 'Female');
    await tester.ensureVisible(female);
    await tester.tap(female);
    await tester.tap(primary);
    await tester.pumpAndSettle();
    expect(find.text('Your languages'), findsOneWidget);
    expect(find.text('Step 2 of 3'), findsOneWidget);

    Future<void> pick(Finder trigger, String label, String code) async {
      await tester.ensureVisible(trigger);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('language-picker-search')),
        label,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('language-option-$code')));
      await tester.pumpAndSettle();
    }

    await pick(find.byKey(const ValueKey('onboarding-native')), 'French', 'fr');
    final add = find.byKey(const ValueKey('onboarding-add-learning'));
    await pick(add, 'Spanish', 'es');
    await pick(add, 'German', 'de');
    expect(add, findsNothing);

    await tester.tap(find.byType(BackButtonIcon));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(name).controller!.text, 'Salma');
    expect(tester.widget<ChoiceChip>(female).selected, isTrue);
    await tester.tap(primary);
    await tester.pumpAndSettle();
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('German'), findsOneWidget);

    await tester.tap(primary);
    await tester.pumpAndSettle();
    expect(find.text('Make it yours'), findsOneWidget);
    expect(find.text('Step 3 of 3'), findsOneWidget);
    expect(find.text('Optional. You can change these later.'), findsOneWidget);
    expect(find.text('Skip for now'), findsNothing);

    final interest = find.widgetWithText(FilterChip, 'Music');
    await tester.ensureVisible(interest);
    await tester.pumpAndSettle();
    expect(interest.hitTestable(), findsOneWidget);
    await tester.tap(interest);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(interest).selected, isTrue);
    await tester.tap(primary);
    await tester.pumpAndSettle();
    expect(profile.attempts, hasLength(1));
    expect(tester.widget<FilterChip>(interest).selected, isTrue);
    expect(tester.widget<FilledButton>(primary).onPressed, isNotNull);
    expect(primary.hitTestable(), findsOneWidget);
    // Allow the user to read the error before retrying.
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(primary);
    await tester.pumpAndSettle();

    expect(profile.attempts, hasLength(2));
    expect(profile.attempts.last.toJson(), profile.attempts.first.toJson());
    expect(profile.attempts.last.toJson(), {
      'displayName': 'Salma',
      'nativeLanguage': 'fr',
      'gender': 'FEMALE',
      'learningLanguages': [
        {'languageCode': 'es', 'proficiencyLevel': 'BEGINNER'},
        {'languageCode': 'de', 'proficiencyLevel': 'BEGINNER'},
      ],
      'interests': ['MUSIC'],
    });
    expect(tester.takeException(), isNull);
  });
}
