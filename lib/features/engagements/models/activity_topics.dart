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

String recommendedActivityCode(String topic) => switch (topic.trim()) {
  'Grammar & vocabulary' || 'Pronunciation' => 'WORD_CHALLENGE',
  'Movies & books' => 'FINISH_SENTENCE',
  'News & ideas' => 'POLL',
  _ => 'HOT_SEAT',
};
