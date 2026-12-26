/// Prefer the saved topic order without hiding any catalog choices.
/// Unknown topics and unsupported languages retain the normal catalog.
List<T> prioritizeActivityTopics<T>(
  List<T> items,
  List<String> topics,
  String Function(T) categoryId,
) {
  if (topics.isEmpty) return items;
  final favoriteTopics = topics.toSet();
  return [
    for (final topic in favoriteTopics)
      ...items.where((item) => categoryId(item) == topic),
    ...items.where((item) => !favoriteTopics.contains(categoryId(item))),
  ];
}

/// Known room categories map to the catalog; a custom topic is never guessed
/// from somebody's profile or sent to a recommendation service.
String? roomActivityCategory(String topic) => switch (topic.trim()) {
  'Daily life' || 'Just chatting' => 'daily_life',
  'Travel & culture' => 'geography',
  'Food & cooking' => 'food',
  'Movies & books' ||
  'Pronunciation' ||
  'Grammar & vocabulary' => 'books_language',
  'Work & study' => 'work_study',
  _ => null,
};

/// Both question marks are recognized, including an Arabic room title.
bool roomHasAuthoredQuestion(String title) {
  final text = title.trim();
  return text.endsWith('?') || text.endsWith('؟');
}

/// Room context decides which activity is useful, not just which is popular.
String recommendedActivityCode(
  String topic, {
  int speakers = 0,
  int listeners = 0,
  bool hasRoomQuestion = false,
  bool quizAvailable = true,
}) {
  if (hasRoomQuestion) return 'HOT_SEAT';
  return switch (topic.trim()) {
    'Grammar & vocabulary' || 'Pronunciation' => 'WORD_CHALLENGE',
    'Movies & books' => 'FINISH_SENTENCE',
    'News & ideas' => 'POLL',
    _ when listeners >= 4 && listeners > speakers * 1.5 =>
      quizAvailable ? 'QUIZ_ROUND' : 'POLL',
    _ when speakers >= 3 => 'FINISH_SENTENCE',
    _ => 'HOT_SEAT',
  };
}

/// An optional writing starter in the practice language, never sent by itself.
String? storyTwistStarter(String language) =>
    switch (language.toLowerCase().split(RegExp(r'[-_]')).first) {
      'en' => 'Suddenly, ',
      'fr' => 'Soudain, ',
      'ar' => 'فجأة، ',
      _ => null,
    };
