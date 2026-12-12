import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTabBar, CupertinoAlertDialog;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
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
