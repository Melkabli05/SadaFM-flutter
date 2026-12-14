import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';

void main() {
  test('German rooms use the English starter for the selected local day', () {
    final prompt = DailyConversationPrompt.forLanguage(
      'de',
      now: DateTime(1970, 1, 6),
    );

    expect(prompt.practiceLanguage, 'de');
    expect(prompt.topicLanguage, 'en');
    expect(prompt.topic, 'What song can you listen to on repeat?');
    expect(prompt.category, 'music');
  });

  test('supported languages use their own translated conversation starter', () {
    final prompt = DailyConversationPrompt.forLanguage(
      'fr-CA',
      now: DateTime(1970, 1, 6),
    );

    expect(prompt.practiceLanguage, 'fr');
    expect(prompt.topicLanguage, 'fr');
    expect(prompt.topic, 'Quelle chanson peux-tu écouter en boucle ?');
  });
}
