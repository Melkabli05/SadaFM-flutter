/// Public, server-authored engagement summary; never exposes activity content.
class ListedRoomEngagement {
  const ListedRoomEngagement({
    required this.revision,
    required this.activity,
    required this.pollOpen,
    required this.pollEndsAtMillis,
  });

  static ListedRoomEngagement? tryParse(Object? json) {
    if (json is! Map<String, dynamic> || json['revision'] is! int) return null;
    return ListedRoomEngagement(
      revision: json['revision'] as int,
      activity: json['activity'] is String ? json['activity'] as String : null,
      pollOpen: json['pollOpen'] == true,
      pollEndsAtMillis: json['pollEndsAt'] is int
          ? json['pollEndsAt'] as int
          : null,
    );
  }

  final int revision;
  final String? activity;
  final bool pollOpen;
  final int? pollEndsAtMillis;

  bool hasOpenPoll(int nowMillis) =>
      pollOpen && (pollEndsAtMillis == null || pollEndsAtMillis! > nowMillis);
}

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
    this.engagement,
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
    ListedRoomEngagement.tryParse(data['engagement']),
  );
  final String id, title, topic, language;
  final String? host;
  final String? hostAvatarUrl;
  final List<RoomSpeakerPreview> speakerProfiles;
  final String? hostId;
  final ListedRoomEngagement? engagement;
  final int count;
  ListedRoom withCount(int value) => _copy(count: value);

  ListedRoom withEngagement(ListedRoomEngagement? summary) =>
      summary == null ||
          (engagement != null && summary.revision <= engagement!.revision)
      ? this
      : _copy(engagement: summary);

  ListedRoom _copy({int? count, ListedRoomEngagement? engagement}) =>
      ListedRoom(
        id,
        title,
        topic,
        language,
        host,
        count ?? this.count,
        hostAvatarUrl,
        speakerProfiles,
        hostId,
        engagement ?? this.engagement,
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
        final previous = _rooms;
        _rooms = {
          for (final room in list)
            room.id: room.withEngagement(previous?[room.id]?.engagement),
        };
        _closedRoomIds.clear();
        _participantCounts.clear();
      case 'ROOM_OPENED' || 'ROOM_UPDATED':
        final room = ListedRoom.fromJson(event['room'] as Map<String, dynamic>);
        _closedRoomIds.remove(room.id);
        _participantCounts.remove(room.id);
        _rooms?[room.id] = room.withEngagement(_rooms?[room.id]?.engagement);
      case 'ROOM_CLOSED':
        final id = event['roomId'] as String;
        _closedRoomIds.add(id);
        _participantCounts.remove(id);
        _rooms?.remove(id);
      case 'ROOM_ENGAGEMENT':
        final room = _rooms?[event['roomId']];
        final summary = ListedRoomEngagement.tryParse(event['engagement']);
        if (room == null || summary == null) return null;
        final updated = room.withEngagement(summary);
        if (identical(room, updated)) return null;
        _rooms![room.id] = updated;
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
