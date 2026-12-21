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
    expect(find.byKey(const ValueKey('sada-nav-create')), findsOneWidget);

    await tester.tap(find.text('Join room').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Minimize'));
    await tester.pumpAndSettle();
    final player = find.byKey(const ValueKey('room-player-surface'));
    expect(player, findsOneWidget);
    expect(
      tester.getRect(player).bottom,
      lessThanOrEqualTo(tester.getRect(tabBar).top),
    );

    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(player, findsOneWidget);
    expect(
      tester.getRect(player).bottom,
      lessThanOrEqualTo(tester.getRect(tabBar).top),
    );
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
