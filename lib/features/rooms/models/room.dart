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
  });
  final String id, title, language, host;
  final int count, maxStageSeats;
  final String? topic, nativeLanguage;
  final bool owned;
  List<String> get speakers => owned
      ? [host]
      : [
          host,
          if (host != 'Jilali') 'Jilali',
          ...[
            'Adam',
            'Nora',
            'Chadia',
            'Imane',
            'Omar',
            'Sarah',
          ].where((n) => n != host),
        ].take(maxStageSeats).toList();
}
