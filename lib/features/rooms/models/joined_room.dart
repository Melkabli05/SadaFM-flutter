import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';

class RoomSpeaker {
  const RoomSpeaker(this.id, this.name, this.avatarUrl, {this.nativeLanguage});
  factory RoomSpeaker.fromJson(Map<String, dynamic> data) => RoomSpeaker(
    data['userId'] as String,
    data['displayName'] as String?,
    data['avatarUrl'] as String?,
    nativeLanguage: data['nativeLanguage'] as String?,
  );
  final String id;
  final String? name;
  final String? avatarUrl;
  final String? nativeLanguage;
}

class RoomAudiencePage {
  RoomAudiencePage.fromJson(Map<String, dynamic> data)
    : audiencePreview = (data['audiencePreview'] as List)
          .cast<Map<String, dynamic>>()
          .map(RoomSpeaker.fromJson)
          .toList(),
      hasMoreAudience = data['hasMoreAudience'] as bool,
      nextCursor = data['nextCursor'] as String?;

  final List<RoomSpeaker> audiencePreview;
  final bool hasMoreAudience;
  final String? nextCursor;
}

class RoomMessage {
  const RoomMessage(this.id, this.author, this.content, this.type, this.pinned);
  final String id, author, content, type;
  final bool pinned;
}

class JoinedRoom {
  JoinedRoom.fromJson(Map<String, dynamic> data)
    : room = ListedRoom.fromJson(data['room'] as Map<String, dynamic>),
      role = data['role'] as String,
      hostId = data['room']['hostId'] as String,
      maxStageSeats = data['room']['maxStageSeats'] as int,
      canManage = data['role'] == 'HOST' || data['isModerator'] == true,
      snapshot = data['snapshot'] as Map<String, dynamic>;
  JoinedRoom._({
    required this.room,
    required this.role,
    required this.hostId,
    required this.maxStageSeats,
    required this.canManage,
    required this.snapshot,
  });
  final ListedRoom room;
  final String role, hostId;
  final int maxStageSeats;
  bool get hasSeat => speakers.length < maxStageSeats;
  List<String> get moderators =>
      (snapshot['moderators'] as List).cast<String>();
  bool canModerate(String actor, String target) =>
      canManage &&
      actor != target &&
      target != hostId &&
      (role == 'HOST' || !moderators.contains(target));

  final bool canManage;
  List<RoomSpeaker> get queue => (snapshot['handRaiseProfiles'] as List)
      .cast<Map<String, dynamic>>()
      .map(RoomSpeaker.fromJson)
      .toList();
  final Map<String, dynamic> snapshot;
  JoinedRoom withRoomMetadata(Map<String, dynamic> data) => JoinedRoom._(
    room: ListedRoom.fromJson(data),
    role: role,
    hostId: hostId,
    maxStageSeats: data['maxStageSeats'] as int,
    canManage: canManage,
    snapshot: snapshot,
  );
  List<RoomSpeaker> get speakers => (snapshot['speakers'] as List)
      .cast<Map<String, dynamic>>()
      .map(RoomSpeaker.fromJson)
      .toList();
  List<RoomSpeaker> get audience =>
      (snapshot['audience']['audiencePreview'] as List)
          .cast<Map<String, dynamic>>()
          .map(RoomSpeaker.fromJson)
          .toList();
  int get audienceCount => snapshot['audienceCount'] as int? ?? audience.length;
  bool get hasMoreAudience =>
      snapshot['audience']['hasMoreAudience'] as bool? ?? false;
  String? get nextAudienceCursor =>
      snapshot['audience']['nextCursor'] as String?;
  bool raised(String id) => (snapshot['handRaiseQueue'] as List).contains(id);
  bool hostMuted(String id) => (snapshot['hostMuted'] as List).contains(id);
  bool invited(String id) =>
      (snapshot['pendingInvites'] as List? ?? []).contains(id);
  bool get chatMuted => snapshot['chat']['muted'] as bool;
  bool get microMic => snapshot['engagement']?['microMicEnabled'] == true;
  Map<String, dynamic>? get poll =>
      snapshot['engagement']?['poll'] as Map<String, dynamic>?;
  Map<String, dynamic>? get activity =>
      snapshot['engagement']?['activity'] as Map<String, dynamic>?;
  List<RoomMessage> get messages => [
    for (final m in snapshot['chat']['comments'] as List)
      RoomMessage(
        m['id'] as String,
        m['authorId'] as String,
        m['content'] as String,
        m['type'] as String,
        m['pinnedAt'] != null,
      ),
  ];
  String? get chatTopic => snapshot['chat']['topic'] as String?;
  List<String> get mutedCommenters =>
      (snapshot['chat']['mutedUsers'] as List? ?? const []).cast<String>();
}
