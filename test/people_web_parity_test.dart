import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/demo_member_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/screens/people_screen.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_item.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_browse_header.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_identity_row.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

void main() {
  testWidgets('preview and live People use the same accessible grid rule', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(820, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget app(double textScale) => ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const PeopleScreen(),
      ),
    );
    final rows = find.byType(PeopleIdentityRow);
    await tester.pumpWidget(app(1));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(rows.at(0)).dy, tester.getTopLeft(rows.at(1)).dy);
    await tester.tap(find.byKey(const ValueKey('people-mode-1')));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(rows.at(1)).dy,
      greaterThan(tester.getTopLeft(rows.at(0)).dy),
    );
    await tester.tap(find.byKey(const ValueKey('people-mode-0')));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(2));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(rows.at(1)).dy,
      greaterThan(tester.getTopLeft(rows.at(0)).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('People keeps language context before the primary action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var opens = 0;
    var follows = 0;
    var changesAlerts = 0;

    Future<void> show({required bool followed, bool enlarged = false}) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: Locale(enlarged ? 'ar' : 'en'),
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(enlarged ? 2 : 1)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  MemberDirectoryItem(
                    member: MemberSummary.fromJson({
                      'id': 'hana',
                      'displayName': 'Hana',
                      'username': 'hana',
                      'nativeLanguage': 'fr',
                      'learningLanguages': [
                        {'languageCode': 'ar'},
                      ],
                      'followedByMe': followed,
                    }),
                    imageOrigin: Uri.https('test.invalid'),
                    isMatchCard: false,
                    showConnectionActions: true,
                    showLiveNotifications: followed,
                    isBusy: false,
                    onOpenProfile: () => opens++,
                    onToggleFollow: () => follows++,
                    onOpenLiveNotifications: () => changesAlerts++,
                    onBlock: () {},
                    onJoinRoom: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(followed: false);
    final follow = find.widgetWithText(FilledButton, 'Follow');
    final title = find.text('Hana');
    final labels = find.textContaining('French', findRichText: true);
    expect(tester.getTopLeft(title).dy, lessThan(tester.getTopLeft(labels).dy));
    expect(
      tester.getTopLeft(labels).dy,
      lessThan(tester.getTopLeft(follow).dy),
    );
    await tester.tap(title);
    await tester.tap(follow);
    expect((opens, follows), (1, 1));
    expect(find.text('Message'), findsNothing);

    await show(followed: true);
    expect(follow, findsNothing);
    expect(find.text('Message'), findsOneWidget);
    expect(find.byTooltip('Live alerts'), findsNothing);
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    final menu = find.byType(MenuItemButton);
    expect(menu, findsNWidgets(3));
    await tester.tap(find.widgetWithText(MenuItemButton, 'Live alerts'));
    await tester.pumpAndSettle();
    expect(changesAlerts, 1);

    await show(followed: true, enlarged: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Explore keeps both language roles and only one social action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final semantics = tester.ensureSemantics();
    final member = MemberSummary.fromJson({
      'id': 'hana',
      'displayName': 'Hana',
      'username': 'hana',
      'nativeLanguage': 'fr',
      'learningLanguages': [
        {'languageCode': 'ar'},
      ],
      'followedByMe': false,
    }).withLiveRoom('confirmed-room');
    var followed = 0;
    for (final (locale, theme, scale) in [
      (const Locale('en'), SadaTheme.light, 1.0),
      (const Locale('ar'), SadaTheme.dark, 2.0),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: locale,
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  MemberDirectoryItem(
                    member: member,
                    imageOrigin: Uri.https('test.invalid'),
                    isMatchCard: false,
                    showLiveNotifications: false,
                    isBusy: false,
                    onOpenProfile: () {},
                    onToggleFollow: () => followed++,
                    onOpenLiveNotifications: () {},
                    onBlock: () {},
                    onJoinRoom: () => fail('Discovery joins from the profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MemberDirectoryItem));
      final labels = AppLocalizations.of(context)!;
      expect(
        find.text(labels.peopleSpeaksLabel(languageLabel(context, 'fr'))),
        findsOneWidget,
      );
      expect(
        find.text(labels.peopleLearningLabel(languageLabel(context, 'ar'))),
        findsOneWidget,
      );
      expect(find.byType(SadaContextMenu), findsNothing);
      expect(find.text(labels.partnerMatchDetails), findsNothing);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(find.text(labels.peopleQuickHi), findsOneWidget);
      expect(find.text(labels.follow), findsNothing);
      expect(find.text(labels.live), findsOneWidget);
      expect(find.text(labels.joinLiveRoom), findsNothing);
      expect(tester.takeException(), isNull);
    }
    semantics.dispose();
    expect(followed, 0);
  });

  testWidgets(
    'preview People wraps RTL at 200% and opens the offline greeting',
    (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      Uri? opened;
      DmGreetingEntry? greeting;
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const PeopleScreen()),
          GoRoute(
            path: '/chat/:id',
            builder: (_, state) {
              opened = state.uri;
              greeting = state.extra as DmGreetingEntry?;
              return const Scaffold();
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('ar'),
            theme: SadaTheme.highContrastDark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final labels = AppLocalizations.of(
        tester.element(find.byType(PeopleScreen)),
      )!;
      expect(
        tester
            .widget<SearchBar>(find.byKey(const ValueKey('people-search')))
            .hintText,
        labels.peopleSearchShort,
      );
      expect(find.byKey(const ValueKey('people-mode-2')), findsNothing);
      final hi = find.byTooltip(labels.peopleQuickHiTo('Imane'));
      await tester.scrollUntilVisible(
        hi,
        120,
        scrollable: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(hi);
      await tester.pumpAndSettle();
      expect(opened?.path, '/chat/imane');
      expect(opened?.queryParameters['draft'], isNull);
      expect(greeting?.peerId, 'imane');
      expect(greeting?.spokenLanguages, ['ar']);
    },
  );

  testWidgets(
    'preview shares People header and preserves Explore search and filters',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const PeopleScreen()),
          GoRoute(
            path: '/people/:id',
            builder: (_, state) =>
                DemoMemberScreen(state.pathParameters['id']!),
          ),
        ],
      );
      addTearDown(router.dispose);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('people-search'));
      final forYou = find.byKey(const ValueKey('people-mode-0'));
      final explore = find.byKey(const ValueKey('people-mode-1'));
      expect(find.byKey(const ValueKey('people-mode-2')), findsNothing);
      expect(find.text('Connections'), findsNothing);
      final filter = find.byKey(const ValueKey('people-filter-trigger'));
      expect(
        tester.getBottomLeft(explore).dy,
        lessThan(tester.getTopLeft(search).dy),
      );
      expect(tester.widget<SearchBar>(search).hintText, 'Search people');
      final editor = find.descendant(
        of: search,
        matching: find.byType(EditableText),
      );
      expect(
        tester.getCenter(editor).dy,
        closeTo(tester.getCenter(search).dy, 2),
      );

      expect(find.byType(SegmentedButton<String>), findsOneWidget);
      for (final item in [
        find.ancestor(of: forYou, matching: find.byType(TextButton)).first,
        find.ancestor(of: explore, matching: find.byType(TextButton)).first,
        filter,
      ]) {
        expect(tester.getSize(item).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(item).height, greaterThanOrEqualTo(48));
      }
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.widgetWithText(ChoiceChip, 'French'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(search);
      await tester.enterText(search, 'Omar');
      await tester.pumpAndSettle();
      expect(filter, findsOneWidget);
      expect(find.text('Search all people'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('people-applied-spoken')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Text && widget.data == 'Omar',
        ),
        findsNothing,
      );
      expect(find.text('Chadia'), findsNothing);
      await tester.tap(forYou);
      await tester.pumpAndSettle();
      expect(tester.widget<SearchBar>(search).controller!.text, isEmpty);
      expect(filter, findsOneWidget);
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(tester.widget<SearchBar>(search).controller!.text, 'Omar');
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('people-applied-spoken')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Chadia'));
      await tester.tap(find.text('Chadia'));
      await tester.pumpAndSettle();
      expect(find.byType(DemoMemberScreen), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('people-applied-spoken')),
        findsOneWidget,
      );
      await tester.ensureVisible(search);
      await tester.enterText(search, 'Omar');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search all people'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Text && widget.data == 'Omar',
        ),
        findsOneWidget,
      );
      expect(tester.widget<SearchBar>(search).controller!.text, 'Omar');
      expect(find.byKey(const ValueKey('people-applied-spoken')), findsNothing);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets(
    'wide RTL header mirrors its selection and honors Reduce Motion',
    (tester) async {
      tester.view.physicalSize = const Size(840, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final semantics = tester.ensureSemantics();
      var view = 'for-you';
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.highContrastDark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setState) => PeopleBrowseHeader(
                view: view,
                searchController: controller,
                spokenOptions: const [],
                learningOptions: const [],
                spokenLanguage: null,
                learningLanguage: null,
                onSearch: (_) {},
                onClearSearch: controller.clear,
                onSelectView: (value) => setState(() => view = value),
                onOpenFilters: () {},
                onSelectSpokenLanguage: (_) {},
                onRemoveSpokenFilter: () {},
                onRemoveLearningFilter: () {},
              ),
            ),
          ),
        ),
      );
      final forYou = find.byKey(const ValueKey('people-mode-0'));
      final explore = find.byKey(const ValueKey('people-mode-1'));
      final mode = find.byType(SegmentedButton<String>);
      expect(
        tester.getCenter(forYou).dx,
        greaterThan(tester.getCenter(explore).dx),
      );
      expect(tester.getCenter(forYou).dy, tester.getCenter(explore).dy);
      expect(tester.widget<SegmentedButton<String>>(mode).selected, {
        'for-you',
      });
      expect(
        tester.widget<SegmentedButton<String>>(mode).style?.animationDuration,
        Duration.zero,
      );
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(view, 'explore');
      expect(tester.widget<SegmentedButton<String>>(mode).selected, {
        'explore',
      });
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    },
  );
}
