class DemoRoom {
  const DemoRoom(
    this.id,
    this.title,
    this.language,
    this.host,
    this.count, {
    this.owned = false,
  });
  final String id, title, language, host;
  final int count;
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
        ].take(8).toList();
}
