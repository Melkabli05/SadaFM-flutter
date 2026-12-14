import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';

void main() {
  testWidgets('starter opens room discovery', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    expect(find.text('SadaFM'), findsOneWidget);
    expect(find.text('English practice'), findsOneWidget);
  });
  testWidgets('navigation exposes all five destinations', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    for (final label in ['People', 'Chats', 'Alerts', 'Profile', 'Rooms']) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('navigation adapts at the app rail width breakpoint', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(699, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Arabic direction and dark theme apply to app', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('ar'));
    container.read(themeProvider.notifier).select(ThemeMode.dark);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SadaApp.preview(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.text('SadaFM'));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });
  test('Ocean and Coral theme uses designated semantic colors', () {
    expect(SadaTheme.light.colorScheme.primary, const Color(0xff006a70));
    expect(SadaTheme.dark.colorScheme.primary, const Color(0xff78d5da));
    expect(
      SadaTheme.light.colorScheme.secondaryContainer,
      const Color(0xffffdbd1),
    );
  });
}
