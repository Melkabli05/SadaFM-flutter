import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/screens/people_screen.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_item.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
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
                    isMatchCard: true,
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
    final follow = find.widgetWithText(TextButton, 'Follow');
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
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    final menu = find.byType(PopupMenuItem<String>);
    expect(menu, findsNWidgets(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Live alerts'));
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
    var joined = 0;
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
                    onJoinRoom: () => joined++,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final labels = AppLocalizations.of(
        tester.element(find.byType(MemberDirectoryItem)),
      )!;
      expect(
        find.textContaining(labels.theySpeak, findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining(labels.theyAreLearning, findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.text(labels.partnerMatchDetails), findsNothing);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text(labels.follow));
      await tester.tap(find.text(labels.joinLiveRoom));
      expect(tester.takeException(), isNull);
    }
    semantics.dispose();
    expect((followed, joined), (2, 2));
  });

  testWidgets(
    'preview People wraps RTL at 200% and opens Quick Hi as a draft',
    (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      Uri? opened;
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const PeopleScreen()),
          GoRoute(
            path: '/chat/:id',
            builder: (_, state) {
              opened = state.uri;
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
      final hi = find.byTooltip(labels.peopleQuickHiTo('Chadia'));
      await tester.scrollUntilVisible(
        hi,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(hi);
      await tester.pumpAndSettle();
      expect(opened?.path, '/chat/chadia');
      expect(opened?.queryParameters['draft'], 'Salut Chadia ! 👋');
    },
  );
}
