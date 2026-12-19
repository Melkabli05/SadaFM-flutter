/// Ready-made five-question selections from the live service's bundled
/// `engagement/quiz-packs.json` (revision a74d5393). Only public catalog
/// metadata is bundled. The server resolves questions, answers and timing.
class ReadyQuizPack {
  const ReadyQuizPack(this.id, this.language, this.title, this.questionIds);

  final String id, language, title;
  final List<String> questionIds;

  Map<String, Object> get startFields => {
    'type': 'QUIZ_ROUND',
    'quizPackSelection': {'packId': id, 'questionIds': questionIds},
  };

  static List<ReadyQuizPack> forLanguage(String languageTag) {
    final language = languageTag
        .trim()
        .toLowerCase()
        .split(RegExp(r'[-_]'))
        .first;
    return _packs.where((pack) => pack.language == language).toList();
  }
}

const _packs = [
  ReadyQuizPack('capital-cities', 'en', 'Capital cities', [
    'capital-cities-1',
    'capital-cities-2',
    'capital-cities-3',
    'capital-cities-4',
    'capital-cities-5',
  ]),
  ReadyQuizPack('capital-cities-fr', 'fr', 'Capitales', [
    'capital-cities-fr-1',
    'capital-cities-fr-2',
    'capital-cities-fr-3',
    'capital-cities-fr-4',
    'capital-cities-fr-5',
  ]),
  ReadyQuizPack('capital-cities-ar', 'ar', 'عواصم العالم', [
    'capital-cities-ar-1',
    'capital-cities-ar-2',
    'capital-cities-ar-3',
    'capital-cities-ar-4',
    'capital-cities-ar-5',
  ]),
  ReadyQuizPack('landmarks', 'en', 'Landmark trail', [
    'landmarks-1',
    'landmarks-2',
    'landmarks-3',
    'landmarks-4',
    'landmarks-5',
  ]),
  ReadyQuizPack('landmarks-fr', 'fr', 'Parcours des monuments', [
    'landmarks-fr-1',
    'landmarks-fr-2',
    'landmarks-fr-3',
    'landmarks-fr-4',
    'landmarks-fr-5',
  ]),
  ReadyQuizPack('landmarks-ar', 'ar', 'معالم حول العالم', [
    'landmarks-ar-1',
    'landmarks-ar-2',
    'landmarks-ar-3',
    'landmarks-ar-4',
    'landmarks-ar-5',
  ]),
  ReadyQuizPack('everyday-english', 'en', 'Everyday English', [
    'everyday-english-1',
    'everyday-english-2',
    'everyday-english-3',
    'everyday-english-4',
    'everyday-english-5',
  ]),
  ReadyQuizPack('everyday-english-fr', 'fr', 'Expressions anglaises', [
    'everyday-english-fr-1',
    'everyday-english-fr-2',
    'everyday-english-fr-3',
    'everyday-english-fr-4',
    'everyday-english-fr-5',
  ]),
  ReadyQuizPack('everyday-english-ar', 'ar', 'تعبيرات إنجليزية يومية', [
    'everyday-english-ar-1',
    'everyday-english-ar-2',
    'everyday-english-ar-3',
    'everyday-english-ar-4',
    'everyday-english-ar-5',
  ]),
  ReadyQuizPack('food-around-world', 'en', 'Food around the table', [
    'food-around-world-1',
    'food-around-world-2',
    'food-around-world-3',
    'food-around-world-4',
    'food-around-world-5',
  ]),
  ReadyQuizPack('food-around-world-fr', 'fr', 'Saveurs du monde', [
    'food-around-world-fr-1',
    'food-around-world-fr-2',
    'food-around-world-fr-3',
    'food-around-world-fr-4',
    'food-around-world-fr-5',
  ]),
  ReadyQuizPack('food-around-world-ar', 'ar', 'أطباق من العالم', [
    'food-around-world-ar-1',
    'food-around-world-ar-2',
    'food-around-world-ar-3',
    'food-around-world-ar-4',
    'food-around-world-ar-5',
  ]),
  ReadyQuizPack('everyday-science', 'en', 'Everyday science', [
    'everyday-science-1',
    'everyday-science-2',
    'everyday-science-3',
    'everyday-science-4',
    'everyday-science-5',
  ]),
  ReadyQuizPack('everyday-science-fr', 'fr', 'Sciences du quotidien', [
    'everyday-science-fr-1',
    'everyday-science-fr-2',
    'everyday-science-fr-3',
    'everyday-science-fr-4',
    'everyday-science-fr-5',
  ]),
  ReadyQuizPack('everyday-science-ar', 'ar', 'علوم من حياتنا اليومية', [
    'everyday-science-ar-1',
    'everyday-science-ar-2',
    'everyday-science-ar-3',
    'everyday-science-ar-4',
    'everyday-science-ar-5',
  ]),
  ReadyQuizPack('flag-clues', 'en', 'Flags & countries', [
    'flag-clues-1',
    'flag-clues-2',
    'flag-clues-3',
    'flag-clues-4',
    'flag-clues-5',
  ]),
  ReadyQuizPack('flag-clues-fr', 'fr', 'Drapeaux et pays', [
    'flag-clues-fr-1',
    'flag-clues-fr-2',
    'flag-clues-fr-3',
    'flag-clues-fr-4',
    'flag-clues-fr-5',
  ]),
  ReadyQuizPack('flag-clues-ar', 'ar', 'الأعلام والدول', [
    'flag-clues-ar-1',
    'flag-clues-ar-2',
    'flag-clues-ar-3',
    'flag-clues-ar-4',
    'flag-clues-ar-5',
  ]),
];
