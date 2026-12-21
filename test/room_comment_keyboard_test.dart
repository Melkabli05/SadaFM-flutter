import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'Enter stays multiline; modified Enter sends once after IME input',
    (tester) async {
      final controller = TextEditingController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      final sends = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomCommentInput(
              fieldKey: const ValueKey('field'),
              controller: controller,
              focusNode: focus,
              onChanged: (_) {},
              onSend: () => sends.add(controller.text),
            ),
          ),
        ),
      );
      final field = find.byKey(const ValueKey('field'));
      await tester.enterText(field, 'Hello');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(sends, isEmpty);
      expect(
        tester.widget<TextField>(field).textInputAction,
        TextInputAction.newline,
      );
      expect(focus.hasFocus, isTrue);

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Bonjour',
          selection: TextSelection.collapsed(offset: 7),
          composing: TextRange(start: 0, end: 7),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> sendWith(LogicalKeyboardKey modifier) async {
        await tester.sendKeyDownEvent(modifier);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyUpEvent(modifier);
        await tester.pumpAndSettle();
      }

      await sendWith(LogicalKeyboardKey.controlLeft);
      expect(sends, isEmpty);

      await tester.enterText(field, 'Bonjour\nComment ça va ?');
      await sendWith(LogicalKeyboardKey.controlLeft);
      expect(sends, ['Bonjour\nComment ça va ?']);
      await sendWith(LogicalKeyboardKey.metaLeft);
      expect(sends, ['Bonjour\nComment ça va ?', 'Bonjour\nComment ça va ?']);
      expect(tester.takeException(), isNull);
    },
  );
}
