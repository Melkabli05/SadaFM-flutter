class ListedRoom {
  const ListedRoom(
    this.id,
    this.title,
    this.topic,
    this.language,
    this.host,
    this.count, [
    this.hostAvatarUrl,
  ]);
  factory ListedRoom.fromJson(Map<String, dynamic> data) => ListedRoom(
    data['id'] as String,
    data['title'] as String,
    data['topic'] as String? ?? '',
    data['targetLanguage'] as String,
    data['host']?['displayName'] as String?,
    data['participantCount'] as int,
    data['host']?['avatarUrl'] as String?,
  );
  final String id, title, topic, language;
  final String? host;
  final String? hostAvatarUrl;
  final int count;
  ListedRoom withCount(int value) =>
      ListedRoom(id, title, topic, language, host, value, hostAvatarUrl);
}

class RoomDirectory {
  Map<String, ListedRoom>? _rooms;
  List<ListedRoom>? apply(Map<String, dynamic> event) {
    switch (event['type']) {
      case 'SNAPSHOT':
        final list = (event['rooms'] as List).cast<Map<String, dynamic>>().map(
          ListedRoom.fromJson,
        );
        _rooms = {for (final room in list) room.id: room};
      case 'ROOM_OPENED' || 'ROOM_UPDATED':
        final room = ListedRoom.fromJson(event['room'] as Map<String, dynamic>);
        _rooms?[room.id] = room;
      case 'ROOM_CLOSED':
        _rooms?.remove(event['roomId']);
      case 'ROOM_STATS':
        final id = event['roomId'] as String;
        final room = _rooms?[id];
        if (room != null) {
          _rooms![id] = room.withCount(
            event['live']['participantCount'] as int,
          );
        }
      default:
        return null;
    }
    if (_rooms == null) throw const FormatException('Room snapshot missing');
    return List.unmodifiable(_rooms!.values);
  }
}
