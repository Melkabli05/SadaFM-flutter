import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_correction_card.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_correction_composer.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('tap outside hides the keyboard without closing the correction', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: SadaTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => RoomCorrectionComposer(
                  original: 'I am agree.',
                  canSubmit: true,
                  onSubmit: (_) async => true,
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('room-correction-text'));
    expect(tester.widget<TextField>(field).controller!.text, 'I am agree.');
    expect(find.byType(LanguageCorrectionCard), findsNothing);
    expect(find.byKey(const ValueKey('room-correction-tip')), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(field, 'I agree.');
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.byType(LanguageCorrectionCard), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('room-correction-add-tip')));
    await tester.pumpAndSettle();
    final tip = find.byKey(const ValueKey('room-correction-tip'));
    expect(tester.widget<TextField>(tip).focusNode!.hasFocus, isTrue);
    await tester.enterText(tip, 'Agree is already a verb.');
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(12, 12)); // Scrim, above the sheet.
    await tester.pumpAndSettle();
    expect(field, findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, 'I agree.');
    expect(
      tester.widget<TextField>(tip).controller!.text,
      'Agree is already a verb.',
    );
    expect(tester.testTextInput.isVisible, isFalse);

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(12, 12));
    await tester.pumpAndSettle();
    expect(field, findsNothing);
  });

  testWidgets('the Arabic correction preview and Send fit above the keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    final drafts = <RoomCorrectionDraft>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: SadaTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2), disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => RoomCorrectionComposer(
                  original: 'ذهبتو إلى المتجر',
                  canSubmit: true,
                  onSubmit: (draft) async {
                    drafts.add(draft);
                    return true;
                  },
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    final field = find.byKey(const ValueKey('room-correction-text'));
    await tester.enterText(field, 'ذهبت إلى المتجر');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).textDirection, TextDirection.rtl);
    final card = find.byType(LanguageCorrectionCard);
    expect(card, findsOneWidget);
    final corrected = find.descendant(
      of: card,
      matching: find.text('ذهبت إلى المتجر', findRichText: true),
    );
    expect(tester.widget<RichText>(corrected).textDirection, TextDirection.rtl);
    final button = find.byType(FilledButton);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(380));
    final hide = find.byKey(const ValueKey('room-hide-keyboard'));
    await tester.ensureVisible(hide);
    await tester.tap(hide);
    await tester.pumpAndSettle();
    expect(field, findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, 'ذهبت إلى المتجر');
    expect(
      tester.testTextInput.log.any((call) => call.method == 'TextInput.hide'),
      isTrue,
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(drafts.single.corrected, 'ذهبت إلى المتجر');
    expect(tester.takeException(), isNull);
  });
}
