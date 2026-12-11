Map<String, String> cursorQuery(
  int size,
  int max,
  String? afterCreatedAt,
  String? afterId,
) {
  if (size < 1 || size > max || (afterCreatedAt == null) != (afterId == null))
    throw ArgumentError('Invalid page or incomplete cursor');
  return {
    'size': '$size',
    if (afterCreatedAt != null) 'afterCreatedAt': afterCreatedAt,
    if (afterId != null) 'afterId': afterId,
  };
}
