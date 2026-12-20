/// Public catalog metadata from the live service's bundled quiz-packs.json
/// (blob ce12c95af087b6ba3399ab8ee7142d64be4537a2). All 18 packs contain exactly 100
/// sequential IDs: 1–34 easy, 35–67 medium, 68–100 hard. Questions,
/// answers, timing and scoring remain entirely server-owned.
enum QuizPackDifficulty { all, easy, medium, hard }

class ReadyQuizPack {
  const ReadyQuizPack(this.id, this.language, this.title, this.category);

  final String id, language, title, category;
  String get preferenceCategory =>
      switch (id.split(RegExp(r'-(?:fr|ar)$')).first) {
        'capital-cities' || 'landmarks' || 'flag-clues' => 'geography',
        'everyday-english' => 'books_language',
        'food-around-world' => 'food',
        'everyday-science' => 'science',
        _ => '',
      };
  static const lengths = [5, 10, 15, 20];

  List<String> availableIds(QuizPackDifficulty difficulty) {
    final (first, last) = switch (difficulty) {
      QuizPackDifficulty.all => (1, 100),
      QuizPackDifficulty.easy => (1, 34),
      QuizPackDifficulty.medium => (35, 67),
      QuizPackDifficulty.hard => (68, 100),
    };
    return [for (var n = first; n <= last; n++) '$id-$n'];
  }

  /// A new set prefers questions not in the previous preview. No duplicate
  /// questions are ever sent, even when the remaining difficulty pool is small.
  List<String> preview({
    int count = 5,
    QuizPackDifficulty difficulty = QuizPackDifficulty.all,
    List<String> previous = const [],
  }) {
    if (!lengths.contains(count)) throw ArgumentError.value(count, 'count');
    final ids = availableIds(difficulty);
    if (previous.isEmpty) return ids.take(count).toList();
    final seen = previous.toSet();
    ids.shuffle();
    return [
      ...ids.where((id) => !seen.contains(id)),
      ...ids.where(seen.contains),
    ].take(count).toList();
  }

  List<String> get questionIds => preview();

  Map<String, Object> selectionFields(List<String> ids) => {
    'type': 'QUIZ_ROUND',
    'quizPackSelection': {'packId': id, 'questionIds': ids},
  };

  Map<String, Object> get startFields => selectionFields(questionIds);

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
  ReadyQuizPack("capital-cities", "en", "Capital cities", "Geography & Travel"),
  ReadyQuizPack(
    "capital-cities-fr",
    "fr",
    "Capitales",
    "Géographie et voyages",
  ),
  ReadyQuizPack("capital-cities-ar", "ar", "عواصم العالم", "الجغرافيا والسفر"),
  ReadyQuizPack("landmarks", "en", "Landmark trail", "Geography & Travel"),
  ReadyQuizPack(
    "landmarks-fr",
    "fr",
    "Parcours des monuments",
    "Géographie et voyages",
  ),
  ReadyQuizPack("landmarks-ar", "ar", "معالم حول العالم", "الجغرافيا والسفر"),
  ReadyQuizPack(
    "everyday-english",
    "en",
    "Everyday English",
    "Books & Language",
  ),
  ReadyQuizPack(
    "everyday-english-fr",
    "fr",
    "Expressions anglaises",
    "Livres et langues",
  ),
  ReadyQuizPack(
    "everyday-english-ar",
    "ar",
    "تعبيرات إنجليزية يومية",
    "الكتب واللغات",
  ),
  ReadyQuizPack(
    "food-around-world",
    "en",
    "Food around the table",
    "Food & Everyday",
  ),
  ReadyQuizPack(
    "food-around-world-fr",
    "fr",
    "Saveurs du monde",
    "Cuisine et quotidien",
  ),
  ReadyQuizPack(
    "food-around-world-ar",
    "ar",
    "أطباق من العالم",
    "الطعام والحياة اليومية",
  ),
  ReadyQuizPack(
    "everyday-science",
    "en",
    "Everyday science",
    "Science & Nature",
  ),
  ReadyQuizPack(
    "everyday-science-fr",
    "fr",
    "Sciences du quotidien",
    "Sciences et nature",
  ),
  ReadyQuizPack(
    "everyday-science-ar",
    "ar",
    "علوم من حياتنا اليومية",
    "العلوم والطبيعة",
  ),
  ReadyQuizPack("flag-clues", "en", "Flags & countries", "Geography & Travel"),
  ReadyQuizPack(
    "flag-clues-fr",
    "fr",
    "Drapeaux et pays",
    "Géographie et voyages",
  ),
  ReadyQuizPack("flag-clues-ar", "ar", "الأعلام والدول", "الجغرافيا والسفر"),
];
