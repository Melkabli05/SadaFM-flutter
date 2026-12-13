class RoomSpeakerPreview {
  const RoomSpeakerPreview(this.id, this.name, this.avatarUrl);

  factory RoomSpeakerPreview.fromJson(Map<String, dynamic> data) =>
      RoomSpeakerPreview(
        data['userId'] as String,
        data['displayName'] as String?,
        data['avatarUrl'] as String?,
      );

  final String id;
  final String? name;
  final String? avatarUrl;
}

class ListedRoom {
  const ListedRoom(
    this.id,
    this.title,
    this.topic,
    this.language,
    this.host,
    this.count, [
    this.hostAvatarUrl,
    this.speakerProfiles = const [],
    this.hostId,
  ]);
  factory ListedRoom.fromJson(Map<String, dynamic> data) => ListedRoom(
    data['id'] as String,
    data['title'] as String,
    data['topic'] as String? ?? '',
    data['targetLanguage'] as String,
    data['host']?['displayName'] as String?,
    data['participantCount'] as int,
    data['host']?['avatarUrl'] as String?,
    (data['speakerProfiles'] as List? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(RoomSpeakerPreview.fromJson)
        .toList(),
    data['hostId'] as String?,
  );
  final String id, title, topic, language;
  final String? host;
  final String? hostAvatarUrl;
  final List<RoomSpeakerPreview> speakerProfiles;
  final String? hostId;
  final int count;
  ListedRoom withCount(int value) => ListedRoom(
    id,
    title,
    topic,
    language,
    host,
    value,
    hostAvatarUrl,
    speakerProfiles,
    hostId,
  );
}

class RoomDirectoryPage {
  factory RoomDirectoryPage.fromJson(
    Map<String, dynamic> data, {
    int requestedSize = 20,
  }) {
    final rooms = (data['content'] as List)
        .cast<Map<String, dynamic>>()
        .map(ListedRoom.fromJson)
        .toList();
    final hasNext = data['hasNext'] as bool? ?? rooms.length == requestedSize;
    String? afterCreatedAt, afterId;
    final cursors = (data['cursors'] as List).cast<Map<String, dynamic>>();
    if (hasNext && cursors.isNotEmpty) {
      final elements = cursors.last['elements'] as List;
      if (elements.length >= 2) {
        afterCreatedAt = elements[0].toString();
        afterId = elements[1].toString();
      }
    }
    if (hasNext && (afterCreatedAt == null || afterId == null)) {
      throw const FormatException('Room page is missing its next cursor');
    }
    return RoomDirectoryPage._(rooms, hasNext, afterCreatedAt, afterId);
  }

  const RoomDirectoryPage._(
    this.rooms,
    this.hasNext,
    this.afterCreatedAt,
    this.afterId,
  );

  final List<ListedRoom> rooms;
  final bool hasNext;
  final String? afterCreatedAt, afterId;
}

class LiveDirectoryUpdate {
  const LiveDirectoryUpdate(
    this.rooms,
    this.closedRoomIds, {
    this.participantCounts = const {},
  });
  final List<ListedRoom> rooms;
  final Set<String> closedRoomIds;
  final Map<String, int> participantCounts;
}

class RoomDirectory {
  Map<String, ListedRoom>? _rooms;
  final Set<String> _closedRoomIds = {};
  final Map<String, int> _participantCounts = {};

  LiveDirectoryUpdate? apply(Map<String, dynamic> event) {
    switch (event['type']) {
      case 'SNAPSHOT':
        final list = (event['rooms'] as List).cast<Map<String, dynamic>>().map(
          ListedRoom.fromJson,
        );
        _rooms = {for (final room in list) room.id: room};
        _closedRoomIds.clear();
        _participantCounts.clear();
      case 'ROOM_OPENED' || 'ROOM_UPDATED':
        final room = ListedRoom.fromJson(event['room'] as Map<String, dynamic>);
        _closedRoomIds.remove(room.id);
        _participantCounts.remove(room.id);
        _rooms?[room.id] = room;
      case 'ROOM_CLOSED':
        final id = event['roomId'] as String;
        _closedRoomIds.add(id);
        _participantCounts.remove(id);
        _rooms?.remove(id);
      case 'ROOM_STATS':
        final id = event['roomId'] as String;
        final count = event['live']['participantCount'] as int;
        _participantCounts[id] = count;
        final room = _rooms?[id];
        if (room != null) {
          _rooms![id] = room.withCount(count);
        }
      default:
        return null;
    }
    if (_rooms == null) throw const FormatException('Room snapshot missing');
    return LiveDirectoryUpdate(
      List.unmodifiable(_rooms!.values),
      Set.unmodifiable(_closedRoomIds),
      participantCounts: Map.unmodifiable(_participantCounts),
    );
  }
}
