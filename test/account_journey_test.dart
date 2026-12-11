import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';

import 'support/account_journey.dart';

void main() {
  testWidgets(
    'sign in, create profile, discover, view account and sign out',
    accountJourney,
  );
  testWidgets(
    'unconfigured build stays out of fixtures on a small Arabic phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ar')];
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAllTestValues();
      });
      await tester.pumpWidget(const ProviderScope(child: SadaApp()));
      await tester.pumpAndSettle();
      expect(find.text('English practice'), findsNothing);
      expect(
        Directionality.of(tester.element(find.text('SadaFM'))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
