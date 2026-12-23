import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTabBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';

void main() {
  testWidgets('iOS fallback does not cover the minimized room controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    final tabBar = find.byType(CupertinoTabBar);
    expect(tabBar, findsOneWidget);
    final fab = find.byKey(const ValueKey('sada-nav-create'));
    expect(fab, findsOneWidget);
    expect(tester.getRect(fab).bottom, lessThan(tester.getRect(tabBar).top));

    final join = find.byWidgetPredicate(
      (widget) =>
          widget is Text && widget.semanticsLabel == 'Join English practice',
    );
    await tester.ensureVisible(join);
    await tester.tap(join);
    await tester.pumpAndSettle();
    final minimize = find.byKey(const ValueKey('room-header-minimize'));
    expect(minimize.hitTestable(), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Minimize room'), findsOneWidget);
    semantics.dispose();
    await tester.tap(minimize);
    await tester.pumpAndSettle();
    final player = find.byKey(const ValueKey('room-player-surface'));
    expect(player, findsOneWidget);
    expect(tester.getRect(fab).bottom, lessThan(tester.getRect(player).top));
    expect(
      tester.getRect(player).bottom,
      lessThanOrEqualTo(tester.getRect(tabBar).top),
    );

    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(fab, findsNothing);
    final compose = find.byKey(const ValueKey('chat-compose-action'));
    expect(compose, findsOneWidget);
    expect(player, findsOneWidget);
    expect(
      tester.getRect(compose).bottom,
      lessThan(tester.getRect(player).top),
    );
    expect(
      tester.getRect(player).bottom,
      lessThanOrEqualTo(tester.getRect(tabBar).top),
    );
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
