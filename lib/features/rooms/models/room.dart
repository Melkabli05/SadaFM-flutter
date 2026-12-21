class DemoRoomComment {
  const DemoRoomComment(this.author, this.text);
  final String author;
  final String text;
}

class DemoRoom {
  const DemoRoom(
    this.id,
    this.title,
    this.language,
    this.host,
    this.count, {
    this.owned = false,
    this.topic,
    this.nativeLanguage,
    this.maxStageSeats = 8,
    this.audience = const [],
    this.seedComments = const [],
  });
  final String id, title, language, host;
  final int count, maxStageSeats;
  final String? topic, nativeLanguage;
  final bool owned;
  final List<String> audience;
  final List<DemoRoomComment> seedComments;

  static const _speakerPool = [
    'Jilali',
    'Adam',
    'Nora',
    'Chadia',
    'Imane',
    'Omar',
    'Sarah',
    'Lina',
    'Negan',
    'Salma',
    'Youssef',
    'Meryem',
    'Karim',
  ];

  List<String> get speakers => owned
      ? [host]
      : [
          host,
          ..._speakerPool.where((n) => n != host),
        ].take(maxStageSeats).toList();

  List<String> get listeners {
    if (audience.isNotEmpty) return audience;
    final onStage = speakers.toSet();
    final remaining = count - onStage.length;
    if (remaining <= 0) return const [];
    return _speakerPool
        .where((n) => !onStage.contains(n))
        .take(remaining)
        .toList();
  }
}
