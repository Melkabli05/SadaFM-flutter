import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('server timer reaches zero without inventing a result', (
    tester,
  ) async {
    var now = 1000;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ActivityCountdown(
            startedAt: 1000,
            endsAt: 16000,
            now: () => now,
            compact: false,
          ),
        ),
      ),
    );
    expect(find.text('0:15'), findsOneWidget);
    now = 11000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:05'), findsOneWidget);
    now = 16000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:00'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
