import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';

void main() {
  testWidgets('restores the selected tab after the app is recreated', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();

    final navigation = find.byType(SadaExpressiveNavigation);
    expect(
      tester.widget<SadaExpressiveNavigation>(navigation).selectedIndex,
      0,
    );

    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-1')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SadaExpressiveNavigation>(navigation).selectedIndex,
      1,
    );

    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(
      tester.widget<SadaExpressiveNavigation>(navigation).selectedIndex,
      1,
    );
  });
}
