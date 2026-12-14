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

  test('interests and learning objectives select related daily topics', () {
    final technology = DailyConversationPrompt.forLanguage(
      'en',
      now: DateTime(1970, 1, 6),
      interests: const ['TECHNOLOGY'],
    );
    final work = DailyConversationPrompt.forLanguage(
      'en',
      now: DateTime(1970, 1, 6),
      learningObjectives: const ['WORK'],
    );

    expect(technology.category, 'technology');
    expect(technology.topic, 'How might AI change the way we work?');
    expect(technology.personalized, isTrue);
    expect(work.category, 'career');
    expect(work.topic, 'Is remote work a good fit for everyone?');
    expect(work.personalized, isTrue);
  });

  test(
    'topic rotation is deterministic and stays within matching interests',
    () {
      DailyConversationPrompt promptFor(int rotation) =>
          DailyConversationPrompt.forLanguage(
            'en',
            now: DateTime(1970, 1, 6),
            interests: const ['TECHNOLOGY'],
            rotation: rotation,
          );

      expect(promptFor(0).topic, promptFor(0).topic);
      expect(promptFor(0).topic, isNot(promptFor(1).topic));
      expect(promptFor(1).category, 'technology');
    },
  );

  test('unknown preferences fall back to the date-based topic', () {
    final withoutPreferences = DailyConversationPrompt.forLanguage(
      'en',
      now: DateTime(1970, 1, 6),
    );
    final unknown = DailyConversationPrompt.forLanguage(
      'en',
      now: DateTime(1970, 1, 6),
      interests: const ['UNRECOGNIZED'],
    );

    expect(unknown.topic, withoutPreferences.topic);
    expect(unknown.personalized, isFalse);
  });

  test('topic suggestions reuse the daily catalogue and rotate in groups', () {
    List<DailyConversationPrompt> suggestionsFor(int rotation) =>
        DailyConversationPrompt.suggestionsForLanguage(
          'en',
          now: DateTime(1970, 1, 6),
          interests: const ['JUST_FOR_FUN'],
          rotation: rotation,
        );

    final first = suggestionsFor(0);
    final next = suggestionsFor(first.length);

    expect(first, hasLength(3));
    expect(first.map((prompt) => prompt.topic).toSet(), hasLength(3));
    expect(first.every((prompt) => prompt.category == 'everyday'), isTrue);
    expect(first.first.topic, 'What makes a perfect weekend?');
    expect(next.first.topic, isNot(first.first.topic));
    expect(
      DailyConversationPrompt.suggestionsForLanguage('en', count: 0),
      isEmpty,
    );
  });
}
