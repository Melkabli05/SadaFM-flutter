import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

void main() {
  testWidgets('indeterminate indicators adapt and keep one semantic label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      Future<void> render(
        TargetPlatform platform, {
        bool reduceMotion = false,
      }) => tester.pumpWidget(
        MaterialApp(
          themeAnimationDuration: Duration.zero,
          theme: SadaTheme.light.copyWith(platform: platform),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: const Scaffold(
            body: Center(
              child: SadaLoadingIndicator(
                semanticsLabel: 'Waiting for the result',
                showLabel: true,
              ),
            ),
          ),
        ),
      );

      await render(TargetPlatform.android);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Waiting for the result'), findsOneWidget);
      await render(TargetPlatform.iOS);
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Waiting for the result'), findsOneWidget);
      await render(TargetPlatform.iOS, reduceMotion: true);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
      expect(find.text('Waiting for the result'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('expressive loading uses the native SDK and adaptive fallback', (
    tester,
  ) async {
    Future<void> render(TargetPlatform platform, {bool reduced = false}) =>
        tester.pumpWidget(
          MaterialApp(
            themeAnimationDuration: Duration.zero,
            theme: SadaTheme.light.copyWith(platform: platform),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: child!,
            ),
            home: const Scaffold(
              body: SadaLoadingIndicator(
                expressive: true,
                semanticsLabel: 'Loading rooms',
                showLabel: true,
              ),
            ),
          ),
        );

    await render(TargetPlatform.android);
    expect(find.byType(LoadingIndicator), findsOneWidget);
    expect(find.text('Loading rooms'), findsOneWidget);
    await render(TargetPlatform.android, reduced: true);
    expect(find.byType(LoadingIndicator), findsNothing);
    expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
    await render(TargetPlatform.iOS);
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    expect(find.byType(LoadingIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small inline indicators stay within the given space', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: const Scaffold(
          body: Center(
            child: SizedBox.square(
              dimension: 14,
              child: SadaLoadingIndicator(
                semanticsLabel: 'Saving',
                strokeWidth: 2,
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(SadaLoadingIndicator)),
      const Size.square(14),
    );
    expect(tester.takeException(), isNull);
  });
}
