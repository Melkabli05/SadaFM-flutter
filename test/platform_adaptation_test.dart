import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTabBar, CupertinoAlertDialog;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'split-display layout avoids the hinge and follows text direction',
    (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const hinge = DisplayFeature(
        bounds: Rect.fromLTWH(390, 0, 20, 600),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      );
      for (final (direction, expectedLeft) in [
        (TextDirection.ltr, 0.0),
        (TextDirection.rtl, 410.0),
      ]) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 600),
              displayFeatures: [hinge],
            ),
            child: Directionality(
              textDirection: direction,
              child: DisplayFeatureSubScreen(
                child: Builder(
                  builder: (context) => SizedBox(
                    key: const ValueKey('foldable-content'),
                    width: MediaQuery.sizeOf(context).width,
                    height: 100,
                  ),
                ),
              ),
            ),
          ),
        );

        final content = find.byKey(const ValueKey('foldable-content'));
        expect(tester.getTopLeft(content).dx, expectedLeft);
        expect(tester.getSize(content).width, 390);
        expect(MediaQuery.of(tester.element(content)).displayFeatures, isEmpty);
      }
    },
  );

  const tabs = <SadaTabDestination>[
    (
      label: 'Rooms',
      hint: null,
      icon: Icon(Icons.mic_none),
      selectedIcon: Icon(Icons.mic),
    ),
    (
      label: 'People',
      hint: null,
      icon: Icon(Icons.people_outline),
      selectedIcon: Icon(Icons.people),
    ),
  ];

  Widget platformTabs(
    TargetPlatform platform,
    ValueChanged<int> select, {
    double scale = 1,
  }) => MaterialApp(
    theme: SadaTheme.light.copyWith(platform: platform),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Scaffold(
      bottomNavigationBar: SadaPlatformNavigation(
        selectedIndex: 0,
        onSelect: select,
        destinations: tabs,
        chatBadge: 0,
        alertBadge: 0,
        createLabel: 'Create room',
        onCreate: null,
      ),
    ),
  );

  testWidgets('unsupported iOS falls back to Cupertino tabs', (tester) async {
    var selected = -1;
    await tester.pumpWidget(
      platformTabs(TargetPlatform.iOS, (index) => selected = index),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    expect(find.byType(UiKitView), findsNothing);
    await tester.tap(find.text('People'));
    expect(selected, 1);
  });

  testWidgets('Android tabs use Material 3, not an iOS swipe gesture', (
    tester,
  ) async {
    final selected = <int>[];
    await tester.pumpWidget(platformTabs(TargetPlatform.android, selected.add));
    final bar = find.byType(NavigationBar);
    expect(bar, findsOneWidget);
    final rooms = find.byKey(const ValueKey('sada-nav-destination-0'));
    await tester.drag(rooms, const Offset(170, 0));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-1')));
    expect(selected, [1]);
  });

  testWidgets('large text uses the labeled iOS fallback without collisions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(platformTabs(TargetPlatform.iOS, (_) {}, scale: 2));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sada-cupertino-large-tabs')),
      findsOneWidget,
    );
    expect(find.text('People'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('destructive confirmations use an iOS alert action', (
    tester,
  ) async {
    bool? accepted;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light.copyWith(platform: TargetPlatform.iOS),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                accepted = await confirmAction(
                  context,
                  'Delete account?',
                  action: 'Delete',
                  isDestructive: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(accepted, isTrue);
  });

  testWidgets('destructive confirmations use Material alert actions', (
    tester,
  ) async {
    bool? accepted;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light.copyWith(platform: TargetPlatform.android),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                accepted = await confirmAction(
                  context,
                  'Delete account?',
                  action: 'Delete',
                  isDestructive: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.bySubtype<AlertDialog>(), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(accepted, isTrue);
  });
}
