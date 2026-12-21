import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';

void main() {
  const nora = RoomSpeaker('nora-id', 'Nora', null, username: 'nora');
  test(
    'only roster choices create UTF-16 ranges that survive nearby edits',
    () {
      final editor = RoomMentionController(text: '  👋 @no hello');
      addTearDown(editor.dispose);
      editor.selection = const TextSelection.collapsed(offset: 8);
      expect(editor.activeMention?.query, 'no');
      expect(editor.mentions, isEmpty);
      expect(editor.selectMention(nora), isTrue);
      expect(editor.text, '  👋 @nora hello');
      expect(editor.mentionsForTrimmedText.single.toJson(), {
        'userId': 'nora-id',
        'offset': 3,
        'length': 5,
        'username': 'nora',
        'displayName': 'Nora',
      });
      editor.text = 'Hi, ${editor.text.trimLeft()}';
      expect(editor.mentions.single.offset, 7);
      editor.text = editor.text.replaceFirst('@nora', '@nra');
      expect(editor.mentions, isEmpty);
    },
  );

  test('moving the caret can replace a partial token, not adjacent text', () {
    final editor = RoomMentionController(text: 'Hi @norax, then @someone.');
    addTearDown(editor.dispose);
    editor.selection = const TextSelection.collapsed(offset: 6);
    expect(editor.activeMention?.query, 'no');
    expect(editor.selectMention(nora), isTrue);
    expect(editor.text, 'Hi @nora, then @someone.');
    expect(editor.mentions.single.userId, 'nora-id');
    editor.text = 'email@nora.com';
    editor.selection = TextSelection.collapsed(offset: editor.text.length);
    expect(editor.activeMention, isNull);
  });

  test('does not select during IME composition or past the server limit', () {
    final editor = RoomMentionController();
    addTearDown(editor.dispose);
    editor.value = const TextEditingValue(
      text: '@نو',
      selection: TextSelection.collapsed(offset: 3),
      composing: TextRange(start: 1, end: 3),
    );
    expect(editor.activeMention, isNull);
    editor.clear();
    void typeAt() {
      final text = '${editor.text}@';
      editor.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }

    for (var i = 0; i < roomMentionLimit; i++) {
      typeAt();
      expect(editor.selectMention(nora), isTrue);
    }
    typeAt();
    expect(editor.selectMention(nora), isFalse);
    expect(editor.mentions, hasLength(roomMentionLimit));
  });
}
