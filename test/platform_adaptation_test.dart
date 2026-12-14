import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTabBar, CupertinoAlertDialog;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

  testWidgets('bottom navigation uses iOS tabs and preserves selection', (
    tester,
  ) async {
    var selected = -1;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light.copyWith(platform: TargetPlatform.iOS),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          bottomNavigationBar: SadaBottomNavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (index) => selected = index,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.mic_none), label: 'Rooms'),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                label: 'People',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(CupertinoTabBar), findsOneWidget);
    await tester.tap(find.text('People'));
    expect(selected, 1);
  });

  testWidgets('bottom navigation uses Material 3 on Android', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light.copyWith(platform: TargetPlatform.android),
        home: Scaffold(
          bottomNavigationBar: SadaBottomNavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            destinations: const [
              NavigationDestination(icon: Icon(Icons.mic_none), label: 'Rooms'),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                label: 'People',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('large text keeps compact iOS navigation labels from colliding', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            bottomNavigationBar: SadaBottomNavigationBar(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.mic_none),
                  label: 'Rooms',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  label: 'People',
                ),
                NavigationDestination(
                  icon: Icon(Icons.notifications_none),
                  label: 'Alerts',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CupertinoTabBar), findsNothing);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).labelBehavior,
      NavigationDestinationLabelBehavior.onlyShowSelected,
    );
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
