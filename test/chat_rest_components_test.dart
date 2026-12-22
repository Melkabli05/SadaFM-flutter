import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'incoming request uses native buttons at 320dp, Arabic and 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var accepted = 0;
      var declined = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.highContrastDark,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: ChatRequestDecision(
                onAccept: () => accepted++,
                onDecline: () => declined++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final accept = find.byType(FilledButton);
      final decline = find.byType(OutlinedButton);
      expect(tester.getSize(accept).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(decline).height, greaterThanOrEqualTo(48));
      expect(
        tester.getTopLeft(accept).dy,
        lessThan(tester.getTopLeft(decline).dy),
      );
      await tester.tap(accept);
      await tester.tap(decline);
      expect(accepted, 1);
      expect(declined, 1);
    },
  );

  testWidgets(
    'request decisions disable while busy; recovery remains separate',
    (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                const ChatRequestDecision(onAccept: null, onDecline: null),
                ChatRecoveryNotice(
                  message: 'Connection lost',
                  actionLabel: 'Retry',
                  onAction: () => retried++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      await tester.tap(find.text('Retry'));
      expect(retried, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('native report dialog validates blank input and closes safely', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.dark.copyWith(platform: TargetPlatform.iOS),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.7)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showDialog<String>(
                  context: context,
                  builder: (_) => const ChatTextDialog(
                    title: 'Report message',
                    fieldLabel: 'Reason',
                    actionLabel: 'Send',
                    initial: '',
                    maxLength: 64,
                  ),
                );
              },
              child: const Text('Open report'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open report'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 230);
    await tester.pumpAndSettle();
    expect(
      tester.widget<AlertDialog>(find.byType(AlertDialog)).scrollable,
      isTrue,
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'Spam');
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(FilledButton)).bottom,
      lessThanOrEqualTo(410),
    );
    await tester.tap(find.text('Send'));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(result, 'Spam');
    expect(tester.takeException(), isNull);
  });
}
