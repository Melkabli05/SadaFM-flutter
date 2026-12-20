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
