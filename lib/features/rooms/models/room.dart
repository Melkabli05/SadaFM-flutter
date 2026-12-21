class DemoRoomComment {
  const DemoRoomComment(
    this.author,
    this.text, {
    this.id,
    this.replyTo,
    this.corrected,
    this.tip,
    this.reactions = const {},
  });
  final String author;
  final String text;
  final String? id, replyTo, corrected, tip;
  final Map<String, int> reactions;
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

  static const _extraAudiencePool = [
    'Rania',
    'Hamza',
    'Amina',
    'Tarek',
    'Zineb',
    'Mehdi',
    'Hajar',
    'Sofia',
    'Bilal',
    'Yasmine',
    'Aya',
    'Nabil',
    'Malak',
    'Samir',
    'Leila',
    'Idris',
  ];

  List<String> get listeners {
    final onStage = speakers.toSet();
    final remaining = count - onStage.length;
    if (remaining <= 0) return const [];
    final unique = <String>[];
    for (final name in [...audience, ..._speakerPool, ..._extraAudiencePool]) {
      if (!onStage.contains(name) && !unique.contains(name)) {
        unique.add(name);
      }
      if (unique.length >= remaining) break;
    }
    return unique;
  }
}
