import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';

const stageInvitationDuration = Duration(seconds: 60);

/// New messages appended after the live edge retained from the last snapshot.
List<String> appendedRoomCommentIds(
  List<RoomMessage> previous,
  List<RoomMessage> current,
) {
  final oldIds = previous.map((message) => message.id).toSet();
  final lastRetained = current.lastIndexWhere(
    (message) => oldIds.contains(message.id),
  );
  return lastRetained < 0
      ? const []
      : current.skip(lastRetained + 1).map((message) => message.id).toList();
}

class RoomSpeaker {
  const RoomSpeaker(
    this.id,
    this.name,
    this.avatarUrl, {
    this.nativeLanguage,
    this.username,
  });
  factory RoomSpeaker.fromJson(Map<String, dynamic> data) => RoomSpeaker(
    data['userId'] as String,
    data['displayName'] as String?,
    data['avatarUrl'] as String?,
    nativeLanguage: data['nativeLanguage'] as String?,
    username: data['username'] as String?,
  );
  final String id;
  final String? name;
  final String? avatarUrl;
  final String? nativeLanguage;
  final String? username;
}

class RoomAudiencePage {
  RoomAudiencePage.fromJson(Map<String, dynamic> data)
    : audiencePreview = (data['audiencePreview'] as List)
          .cast<Map<String, dynamic>>()
          .map(RoomSpeaker.fromJson)
          .toList(),
      hasMoreAudience = data['hasMoreAudience'] as bool,
      nextCursor = data['nextCursor'] as String?,
      searchApplied = data['searchApplied'] == true;

  final List<RoomSpeaker> audiencePreview;
  final bool searchApplied;
  final bool hasMoreAudience;
  final String? nextCursor;
}

class RoomCommentMention {
  const RoomCommentMention({
    required this.userId,
    required this.offset,
    required this.length,
    this.username,
    this.displayName,
  });

  factory RoomCommentMention.fromJson(Map<String, dynamic> data) =>
      RoomCommentMention(
        userId: data['userId'] as String,
        offset: data['offset'] as int,
        length: data['length'] as int,
        username: data['username'] as String?,
        displayName: data['displayName'] as String?,
      );

  final String userId;
  final int offset;
  final int length;
  final String? username;
  final String? displayName;

  Map<String, Object?> toJson() => {
    'userId': userId,
    'offset': offset,
    'length': length,
    if (username != null) 'username': username,
    if (displayName != null) 'displayName': displayName,
  };
}

class RoomMessage {
  const RoomMessage({
    required this.id,
    required this.author,
    required this.content,
    required this.type,
    required this.pinned,
    this.createdAt,
    this.pinnedAt,
    this.correctedContent,
    this.correctionStatus,
    this.correctionForAuthorId,
    this.replyTo,
    this.tip,
    this.mentions = const [],
    this.width,
    this.height,
  });

  factory RoomMessage.fromJson(Map<String, dynamic> data) => RoomMessage(
    id: data['id'] as String,
    author: data['authorId'] as String,
    content: data['content'] as String,
    type: data['type'] as String,
    pinned: data['pinnedAt'] != null,
    createdAt: DateTime.tryParse(data['createdAt'] as String? ?? ''),
    pinnedAt: DateTime.tryParse(data['pinnedAt'] as String? ?? ''),
    correctedContent: data['correctedContent'] as String?,
    correctionStatus: data['correctionStatus'] as String?,
    correctionForAuthorId: data['correctionForAuthorId'] as String?,
    replyTo: data['replyTo'] as String?,
    tip: data['tip'] as String?,
    mentions: (data['mentions'] as List? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(RoomCommentMention.fromJson)
        .toList(),
    width: data['width'] as int?,
    height: data['height'] as int?,
  );

  final String id, author, content, type;
  final bool pinned;
  final DateTime? createdAt, pinnedAt;
  final String? correctedContent, correctionStatus, correctionForAuthorId;
  final String? replyTo, tip;
  final List<RoomCommentMention> mentions;
  final int? width, height;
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
  bool get isHost => role == 'HOST';
  // UI eligibility follows the latest authoritative room snapshot.
  bool get canStartGame => isHost && activity == null;
  bool get canOpenPoll => isHost && poll?['status'] != 'OPEN';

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

  /// Null means the current snapshot cannot establish the participant's role.
  /// A locally loaded audience page is usable only while the preview is partial.
  bool? participantOnStage(String id, {bool loadedAudienceMember = false}) {
    if (speakers.any((speaker) => speaker.id == id)) return true;
    if (audience.any((member) => member.id == id) ||
        (hasMoreAudience && loadedAudienceMember)) {
      return false;
    }
    return null;
  }

  bool raised(String id) => (snapshot['handRaiseQueue'] as List).contains(id);
  bool hostMuted(String id) => (snapshot['hostMuted'] as List).contains(id);
  bool invited(String id) =>
      (snapshot['pendingInvites'] as List? ?? []).contains(id);

  Map<dynamic, dynamic>? _stageInviteFor(String id) {
    final details = snapshot['pendingInviteDetails'];
    if (!invited(id) || details is! List) return null;
    for (final invite in details) {
      if (invite is Map && invite['userId'] == id) return invite;
    }
    return null;
  }

  /// Legacy snapshots can contain an invite ID without expiration details.
  DateTime? stageInviteExpiryFor(String id) {
    final value = _stageInviteFor(id)?['expiresAt'];
    return value is String ? DateTime.tryParse(value) : null;
  }

  /// Use the server's sender ID, never the room host as a guess.
  RoomSpeaker? stageInviterFor(String id) {
    final inviterId = _stageInviteFor(id)?['inviterId'];
    if (inviterId is! String || inviterId.isEmpty || inviterId == id) {
      return null;
    }
    for (final person in [...speakers, ...audience]) {
      if (person.id == inviterId && person.name?.trim().isNotEmpty == true) {
        return person;
      }
    }
    if (inviterId == hostId && room.host?.trim().isNotEmpty == true) {
      return RoomSpeaker(inviterId, room.host, room.hostAvatarUrl);
    }
    return null;
  }

  bool get chatMuted => snapshot['chat']['muted'] as bool;
  bool get microMic => snapshot['engagement']?['microMicEnabled'] == true;
  Map<String, dynamic>? get poll =>
      snapshot['engagement']?['poll'] as Map<String, dynamic>?;
  Map<String, dynamic>? get activity =>
      snapshot['engagement']?['activity'] as Map<String, dynamic>?;
  late final standings = RoomStandings.fromSnapshot(
    snapshot['engagement']?['gamification'],
  );
  String? get activityTurnUserId {
    final active = activity;
    if (active?['type'] != 'HOT_SEAT' && active?['type'] != 'FINISH_SENTENCE') {
      return null;
    }
    final userId = active?['speakerUserId'];
    return userId is String && userId.isNotEmpty ? userId : null;
  }

  ({
    String roomId,
    String activityId,
    String? prompt,
    String? turnUserId,
    int? turn,
  })?
  get activityDraftKey {
    final active = activity;
    final activityId = active?['id'];
    if (activityId is! String || activityId.isEmpty) return null;
    return (
      roomId: room.id,
      activityId: activityId,
      prompt: active?['prompt'] as String?,
      turnUserId: activityTurnUserId,
      turn: active?['turn'] is int ? active!['turn'] as int : null,
    );
  }

  List<RoomMessage> get messages => (snapshot['chat']['comments'] as List)
      .cast<Map<String, dynamic>>()
      .map(RoomMessage.fromJson)
      .toList();
  String? get chatTopic => snapshot['chat']['topic'] as String?;
  List<String> get mutedCommenters =>
      (snapshot['chat']['mutedUsers'] as List? ?? const []).cast<String>();
}
