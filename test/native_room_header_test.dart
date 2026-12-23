import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        CupertinoButton,
        CupertinoNavigationBar;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('iOS uses Cupertino controls and a role-aware action sheet', (
    tester,
  ) async {
    var minimized = 0;
    var settings = 0;
    var ended = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.build(Brightness.light, platform: TargetPlatform.iOS),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            appBar: roomHeaderBar(
              context,
              title: const RoomHeaderTitle(
                title: 'Everyday English',
                language: 'en',
                count: 6,
              ),
              onMinimize: () => minimized++,
              actions: [
                RoomHeaderMenu(
                  actions: [
                    SadaMenuAction(
                      label: 'Room settings',
                      icon: Icons.tune,
                      onPressed: () => settings++,
                    ),
                    const SadaMenuAction(
                      label: 'Unavailable action',
                      icon: Icons.more_horiz,
                      onPressed: null,
                    ),
                    SadaMenuAction(
                      label: 'End room for everyone',
                      icon: Icons.power_settings_new,
                      onPressed: () => ended++,
                      destructive: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final bar = find.byType(CupertinoNavigationBar);
    expect(bar, findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(tester.getSize(bar).height, 44);
    expect(
      tester.getCenter(find.text('Everyday English')).dx,
      lessThan(tester.getCenter(bar).dx),
    );
    expect(
      tester.widget<Text>(find.text('Everyday English')).style!.fontSize,
      17,
    );
    expect(tester.widget<Text>(find.text('English')).style!.fontSize, 13);
    expect(
      tester.widget<Text>(find.text('English')).style!.height,
      closeTo(18 / 13, .01),
    );
    expect(
      tester.widget<Text>(find.text('Everyday English')).style!.height,
      closeTo(22 / 17, .01),
    );
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
    expect(find.byIcon(Icons.more_horiz), findsOneWidget);
    expect(find.byType(CupertinoButton), findsNWidgets(2));
    Finder control(IconData glyph) => find.ancestor(
      of: find.byIcon(glyph),
      matching: find.byType(CupertinoButton),
    );
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Minimize room'), findsOneWidget);
    expect(find.bySemanticsLabel('Room actions'), findsOneWidget);
    expect(find.bySemanticsLabel('6 participants'), findsOneWidget);
    expect(find.byIcon(Icons.people_outline), findsOneWidget);
    semantics.dispose();
    final minimize = control(Icons.keyboard_arrow_down);
    expect(tester.getSize(minimize).width, greaterThanOrEqualTo(48));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await tester.tap(minimize);
    expect(minimized, 1);

    final actions = control(Icons.more_horiz);
    await tester.tap(actions);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(find.text('Unavailable action'), findsNothing);
    final end = find.widgetWithText(
      CupertinoActionSheetAction,
      'End room for everyone',
    );
    expect(
      tester.widget<CupertinoActionSheetAction>(end).isDestructiveAction,
      isTrue,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(ended, 0);
    await tester.tap(actions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Room settings'));
    await tester.pumpAndSettle();
    expect(settings, 1);
    expect(find.byType(CupertinoActionSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android keeps the Material menu and its small readable type', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.build(
          Brightness.light,
          platform: TargetPlatform.android,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            appBar: roomHeaderBar(
              context,
              title: const RoomHeaderTitle(
                title: 'Everyday English',
                language: 'en',
                count: 6,
              ),
              onMinimize: () {},
              actions: [
                RoomHeaderMenu(
                  actions: [
                    SadaMenuAction(
                      label: 'Leave room',
                      icon: Icons.logout_rounded,
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppBar)).height, 56);
    expect(
      tester.widget<Text>(find.text('Everyday English')).style!.fontSize,
      16,
    );
    expect(find.byType(CupertinoButton), findsNothing);
    expect(find.byType(CupertinoNavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Room actions'));
    await tester.pumpAndSettle();
    expect(find.text('Leave room'), findsOneWidget);
    expect(find.byType(CupertinoActionSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'iOS lays out the full size Arabic title below the toolbar at 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const title = 'نتحدث عن السفر والثقافات المختلفة';
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.build(
            Brightness.dark,
            platform: TargetPlatform.iOS,
            highContrast: true,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              appBar: roomHeaderBar(
                context,
                title: const RoomHeaderTitle(
                  title: title,
                  language: 'ar',
                  count: 12,
                ),
                onMinimize: () {},
                actions: [
                  RoomHeaderButton(
                    kind: RoomHeaderAction.leave,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final heading = find.text(title);
      expect(tester.widget<Text>(heading).maxLines, 2);
      expect(tester.getSize(heading).height, greaterThan(60));
      expect(MediaQuery.textScalerOf(tester.element(heading)).scale(17), 34);
      expect(
        tester.getSize(find.byType(CupertinoNavigationBar)).height,
        greaterThan(48),
      );
      final leading = find.byIcon(Icons.keyboard_arrow_down);
      final trailing = find.byIcon(Icons.logout_rounded);
      expect(
        tester.getCenter(leading).dx,
        greaterThan(tester.getCenter(trailing).dx),
      );
      expect(
        tester.getTopLeft(heading).dy,
        greaterThan(tester.getCenter(leading).dy),
      );
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      for (final button in tester.widgetList<CupertinoButton>(
        find.byType(CupertinoButton),
      )) {
        expect(button.minimumSize, const Size.square(48));
      }
      expect(tester.takeException(), isNull);
    },
  );
}
