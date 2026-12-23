import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_languages.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/account_profile_view.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_live_room_card.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('demo editor keeps Save above the keyboard and edits locally', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SadaApp.preview(),
      ),
    );
    container.read(routerProvider).go('/edit-profile');
    await tester.pumpAndSettle();

    final save = find.byKey(const ValueKey('profile-editor-save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    final field = find.byType(TextFormField).first;
    await tester.enterText(field, 'Jilali Demo');
    tester.view.viewInsets = const FakeViewPadding(bottom: 270);
    await tester.pumpAndSettle();
    expect(save.hitTestable(), findsOneWidget);
    expect(tester.getBottomRight(save).dy, lessThan(450));
    expect(container.read(profileProvider).name, 'Jilali');
    await tester.tap(save);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(container.read(profileProvider).name, 'Jilali Demo');
    expect(find.text('Jilali Demo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo availability remains a draft until Save', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SadaApp.preview(),
      ),
    );
    container.read(routerProvider).go('/edit-profile');
    await tester.pumpAndSettle();
    final original = container.read(profileProvider);
    final list = find
        .descendant(
          of: find.byType(PageBody),
          matching: find.byType(Scrollable),
        )
        .first;
    final preferences = find.text('Weekly availability');
    await tester.scrollUntilVisible(preferences, 220, scrollable: list);
    await Scrollable.ensureVisible(tester.element(preferences), alignment: .45);
    await tester.pumpAndSettle();
    await tester.tap(preferences.hitTestable());
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('profile-editor-save'));
    final monday = find.byKey(const ValueKey('profile-availability-day-1'));
    final tuesday = find.byKey(const ValueKey('profile-availability-day-2'));
    final morning = find.byKey(
      const ValueKey('profile-availability-slot-MORNING'),
    );
    Finder dayHeading(int day) =>
        find.byKey(ValueKey('profile-availability-heading-$day'));
    await tester.scrollUntilVisible(monday, 180, scrollable: list);
    await Scrollable.ensureVisible(tester.element(monday), alignment: .35);
    await tester.pumpAndSettle();
    expect(dayHeading(2), findsOneWidget);
    await tester.tap(monday.hitTestable());
    await tester.pumpAndSettle();
    expect(dayHeading(1), findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await Scrollable.ensureVisible(tester.element(morning), alignment: .45);
    await tester.pumpAndSettle();
    await tester.tap(morning.hitTestable());
    await tester.pumpAndSettle();

    // Day switches are visual only: Monday's added slot must not leak to Tuesday.
    await Scrollable.ensureVisible(tester.element(tuesday), alignment: .35);
    await tester.pumpAndSettle();
    await tester.tap(tuesday.hitTestable());
    await tester.pumpAndSettle();
    expect(dayHeading(2), findsOneWidget);
    final morningState = tester.widget<Semantics>(
      find.ancestor(of: morning, matching: find.byType(Semantics)).first,
    );
    expect(morningState.properties.toggled, isFalse);
    expect(container.read(profileProvider), same(original));
    await tester.tap(save.hitTestable());
    await tester.pumpAndSettle();
    final details = container.read(profileProvider).details;
    expect(details.availability.toSet(), {
      ...original.details.availability,
      (dayOfWeek: DateTime.monday, slot: 'MORNING'),
    });
    expect(details.timezone, original.details.timezone);
    expect(details.interests, original.details.interests);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'demo Profile shows sample conversation and weekly availability',
    (tester) async {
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
      router.go('/profile');
      await tester.pumpAndSettle();

      expect(find.text('@jilali'), findsOneWidget);
      expect(find.textContaining('Morocco', findRichText: true), findsWidgets);
      final portrait = tester.widget<PersonAvatar>(
        find
            .byWidgetPredicate(
              (widget) => widget is PersonAvatar && widget.name == 'Jilali',
            )
            .first,
      );
      expect(portrait.imageUrl, 'asset:assets/avatars/jilali.jpg');
      expect(find.text('Intermediate'), findsOneWidget);
      expect(find.text('Beginner'), findsOneWidget);

      final availability = find.byKey(
        const ValueKey('profile-view-weekly-availability'),
      );
      final scrollable = find
          .descendant(
            of: find.byType(PageBody),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        availability,
        220,
        scrollable: scrollable,
      );
      expect(find.text('Cooking'), findsOneWidget);
      expect(
        find.textContaining('Speaking confidence', findRichText: true),
        findsOneWidget,
      );
      await tester.drag(scrollable, const Offset(0, -260));
      await tester.pumpAndSettle();
      await tester.tap(availability.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Tuesday'), findsOneWidget);
      expect(find.text('Thursday'), findsOneWidget);
      expect(find.text('Saturday'), findsOneWidget);
      expect(find.textContaining('Africa/Casablanca'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  test('editing the demo profile preserves the fixture details', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final before = container.read(profileProvider);
    final levels = {'en': 'advanced'};
    container
        .read(profileProvider.notifier)
        .update('Jilali', 'New bio', learning: levels);
    levels['en'] = 'beginner';
    final edited = container.read(profileProvider);
    expect(edited.bio, 'New bio');
    expect(edited.learning, {'en': 'advanced'});
    expect(edited.details, same(before.details));
    expect(edited.avatarUrl, before.avatarUrl);
    expect(edited.memberSince, before.memberSince);
  });

  testWidgets('preview counts open the corresponding connection list', (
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
    router.go('/profile');
    await tester.pumpAndSettle();
    for (final (name, index) in [('following', 1), ('followers', 0)]) {
      final target = find.byKey(ValueKey('profile-$name'));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(
        DefaultTabController.of(tester.element(find.byType(TabBarView))).index,
        index,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('owner learning tiles can share a row on wide layouts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 500,
              child: ProfileLearningTiles(
                ownerLayout: true,
                tiles: [
                  ProfileLanguageTile(
                    code: 'en',
                    level: 'intermediate',
                    ownerLayout: true,
                  ),
                  ProfileLanguageTile(
                    code: 'fr',
                    level: 'beginner',
                    ownerLayout: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final tiles = find.byType(ProfileLanguageTile);
    expect(tester.getTopLeft(tiles.first).dy, tester.getTopLeft(tiles.last).dy);
    expect(
      tester.getTopLeft(tiles.first).dx,
      lessThan(tester.getTopLeft(tiles.last).dx),
    );
  });

  testWidgets(
    'profile prioritizes language rows and compact connection actions',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var followers = 0, following = 0, returned = 0, previews = 0;
      final member = const MemberProfile(
        'me',
        'Salma',
        'salma',
        'ar',
        ['en', 'fr'],
        'A longer biography that must come after the languages.',
        null,
        socialStats: MemberSocialStats(followerCount: 12, followingCount: 24),
      );
      Widget app(Locale locale, double scale) => ProviderScope(
        overrides: [
          profileLanguagesProvider('me').overrideWith(
            (ref) async => const LanguageMatrix(
              nativeLanguages: ['ar'],
              learningLanguages: [
                LearningLanguageEntry('en', 'ADVANCED'),
                LearningLanguageEntry('fr', 'BEGINNER'),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          theme: SadaTheme.light,
          darkTheme: SadaTheme.dark,
          themeMode: locale.languageCode == 'ar'
              ? ThemeMode.dark
              : ThemeMode.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: AccountProfileView(
              member: member,
              hasNewFollowers: true,
              imageOrigin: Uri.https('test.invalid'),
              roomId: 'live-room',
              roomHighlight: ProfileLiveRoomCard(
                title: 'English practice',
                count: 1,
                onReturnToRoom: () => returned++,
              ),
              onUploadAvatar: (_, _) async {},
              onEditProfile: () {},
              onPreviewProfile: () => previews++,
              onOpenFollowers: () => followers++,
              onOpenFollowing: () => following++,
              onOpenAchievements: () {},
              onSignOut: () {},
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(const Locale('en'), 1));
      await tester.pumpAndSettle();
      final left = find.byKey(const ValueKey('profile-followers'));
      final right = find.byKey(const ValueKey('profile-following'));
      expect(
        find.descendant(of: left, matching: find.text('New followers')),
        findsOneWidget,
      );
      expect(tester.getTopLeft(left).dy, tester.getTopLeft(right).dy);
      await tester.tap(left);
      await tester.tap(right);
      expect((followers, following), (1, 1));
      await tester.tap(find.text('Preview profile'));
      expect(previews, 1);
      expect(find.byType(ProfileLanguageTile), findsNWidgets(3));
      expect(find.text('ع'), findsOneWidget);
      final tiles = find.byType(ProfileLanguageTile);
      final lastLanguage = tiles.last;
      expect(
        tester.getTopLeft(tiles.at(1)).dy,
        lessThan(tester.getTopLeft(tiles.at(2)).dy),
      );
      expect(
        tester.getTopLeft(tiles.at(1)).dx,
        tester.getTopLeft(tiles.at(2)).dx,
      );
      final hero = tester.widget<Card>(
        find.byKey(const ValueKey('owner-profile-identity')),
      );
      expect(hero.shape, SadaShapes.expressiveSurface);
      final edit = tester.widget<FilledButton>(
        find.byKey(const ValueKey('owner-profile-edit')),
      );
      expect(edit.style!.sizeVariant, ButtonSizeVariant.medium);
      expect(edit.style!.shapeVariant, ButtonShapeVariant.round);
      expect(
        tester.getSize(find.byKey(const ValueKey('owner-profile-edit'))).height,
        greaterThanOrEqualTo(56),
      );
      final live = find.widgetWithText(FilledButton, 'Return to room');
      await tester.ensureVisible(live);
      await tester.tap(live);
      expect(returned, 1);
      expect(find.text('You’re live'), findsOneWidget);
      final bio = find.text(member.bio);
      await tester.scrollUntilVisible(
        bio,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(lastLanguage).dy,
        lessThan(tester.getTopLeft(bio).dy),
      );
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(320, 680);
      await tester.pumpWidget(app(const Locale('ar'), 2));
      await tester.pumpAndSettle();
      final list = find.byType(ListView).first;
      await tester.drag(list, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.ensureVisible(right);
      expect(tester.getTopLeft(left).dy, lessThan(tester.getTopLeft(right).dy));
      Finder language(String code) => find.byWidgetPredicate(
        (widget) => widget is ProfileLanguageTile && widget.code == code,
      );
      await tester.scrollUntilVisible(
        language('fr'),
        180,
        scrollable: find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(language('en')).dy,
        lessThan(tester.getTopLeft(language('fr')).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
