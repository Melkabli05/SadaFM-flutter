import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

class RoomApi {
  const RoomApi(this.http);
  final ApiClient http;
  List<String> _room(String id, List<String> suffix) => [
    'voice-rooms',
    id,
    ...suffix,
  ];
  Future<ApiResponse> room(String id, {bool includeSpeakers = true}) =>
      http.request(
        'GET',
        _room(id, []),
        query: {if (includeSpeakers) 'expand': 'speakers'},
      );
  Future<ApiResponse> snapshot(String id) =>
      http.request('GET', _room(id, ['participants', 'snapshot']));
  Future<ApiResponse> create({
    required String title,
    required String topic,
    required String targetLanguage,
    required String nativeLanguage,
    required int maxStageSeats,
  }) => http.request(
    'POST',
    ['voice-rooms'],
    body: {
      'title': title,
      'topic': topic,
      'targetLanguage': targetLanguage,
      'nativeLanguage': nativeLanguage,
      'maxStageSeats': maxStageSeats,
    },
  );
  Future<ApiResponse> updateSettings(
    String id, {
    required String title,
    required String topic,
    required int maxStageSeats,
  }) => http.request(
    'PATCH',
    _room(id, []),
    body: {'title': title, 'topic': topic, 'maxStageSeats': maxStageSeats},
  );
  Future<ApiResponse> invite(String id, String member) =>
      http.request('POST', _room(id, ['stage', 'invite', member]));
  Future<ApiResponse> cancelInvite(String id, String member) =>
      http.request('DELETE', _room(id, ['stage', 'invite', member]));
  Future<ApiResponse> joinStage(String id) =>
      http.request('POST', _room(id, ['stage', 'join']));
  Future<ApiResponse> muteSpeaker(String id, String member, bool mute) => http
      .request(mute ? 'POST' : 'DELETE', _room(id, ['stage', 'mute', member]));
  Future<ApiResponse> moveToAudience(String id, String member) =>
      http.request('POST', _room(id, ['stage', 'demote', member]));
  Future<ApiResponse> setModerator(String id, String member, bool grant) =>
      http.request(
        grant ? 'POST' : 'DELETE',
        _room(id, ['stage', 'moderator', member]),
      );
  Future<ApiResponse> approve(String id, String member) =>
      http.request('POST', _room(id, ['stage', 'promote', member]));
  Future<ApiResponse> lowerHand(String id, String member) =>
      http.request('DELETE', _room(id, ['stage', 'raise-hand', member]));
  Future<ApiResponse> declineInvite(String id) =>
      http.request('POST', _room(id, ['stage', 'invite', 'decline']));
  Future<ApiResponse> join(String id) =>
      http.request('POST', _room(id, ['participants', 'join']));
  Future<ApiResponse> leave(String id, String? successor) => http.request(
    'POST',
    _room(id, ['participants', 'leave']),
    body: successor == null ? null : {'successorUserId': successor},
  );
  Future<ApiResponse> selfMute(String id, bool muted) => http.request(
    'PUT',
    _room(id, ['stage', 'self-mute']),
    body: {'muted': muted},
  );
  Future<ApiResponse> reactToRoom(String id, String reaction) => http.request(
    'POST',
    _room(id, ['reactions']),
    body: {'reaction': reaction},
  );
  Future<ApiResponse> comment(
    String id, {
    required String type,
    required String content,
    String? correctedContent,
    String? replyTo,
    String? tip,
    List<RoomCommentMention>? mentions,
    int? width,
    int? height,
  }) => http.request(
    'POST',
    _room(id, ['comments']),
    body: {
      'type': type,
      'content': content,
      'correctedContent': ?correctedContent,
      'replyTo': ?replyTo,
      'tip': ?(tip?.isNotEmpty == true ? tip : null),
      'mentions': ?(mentions?.isNotEmpty == true
          ? mentions!.map((mention) => mention.toJson()).toList()
          : null),
      'width': ?width,
      'height': ?height,
    },
  );
  Future<ApiResponse> react(String id, String commentId, String? reaction) =>
      http.request(
        reaction == null ? 'DELETE' : 'PUT',
        _room(id, ['comments', commentId, 'reaction']),
        body: reaction == null ? null : {'reaction': reaction},
      );
  Future<ApiResponse> deleteComment(String id, String commentId) =>
      http.request('DELETE', _room(id, ['comments', commentId]));
  Future<ApiResponse> muteCommenter(String id, String userId, bool muted) =>
      http.request(
        muted ? 'POST' : 'DELETE',
        _room(id, ['comments', 'mute', userId]),
      );
  Future<ApiResponse> pinChatTopic(String id, String text) => http.request(
    'PUT',
    _room(id, ['comments', 'topic']),
    body: {'text': text},
  );
  Future<ApiResponse> clearChatTopic(String id) =>
      http.request('DELETE', _room(id, ['comments', 'topic']));
  Future<ApiResponse> pinComment(String id, String commentId, bool pinned) =>
      http.request(
        pinned ? 'PUT' : 'DELETE',
        _room(id, ['comments', commentId, 'pin']),
      );
  Future<ApiResponse> resolveCorrection(
    String id,
    String commentId,
    String status,
  ) => http.request(
    'PUT',
    _room(id, ['comments', commentId, 'correction-resolution']),
    body: {'status': status},
  );
  Future<ApiResponse> translateComment(
    String id,
    String commentId,
    String targetLanguage,
  ) => http.request(
    'POST',
    _room(id, ['comments', commentId, 'translation']),
    body: {'targetLanguage': targetLanguage},
  );
  Future<ApiResponse> acceptInvite(String id) =>
      http.request('POST', _room(id, ['stage', 'invite', 'accept']));
  Future<ApiResponse> microMic(String id, bool enabled) => http.request(
    'POST',
    _room(id, ['stage', 'micro-mic']),
    body: {'enabled': enabled},
  );
  Future<ApiResponse> joinMicroMic(String id) =>
      http.request('POST', _room(id, ['stage', 'micro-mic', 'join']));
  Future<ApiResponse> extendMicroMic(String id, String targetUserId) =>
      http.request(
        'POST',
        _room(id, ['stage', 'micro-mic', 'extend', targetUserId]),
      );
  Future<ApiResponse> updateNetworkMode(
    String id, {
    required String mode,
    required List<String> secondaryTrackSidsToDrop,
    required List<String> primaryTrackSidsToKeep,
  }) => http.request(
    'POST',
    _room(id, ['stage', 'network-mode']),
    body: {
      'mode': mode,
      'secondaryTrackSidsToDrop': secondaryTrackSidsToDrop,
      'primaryTrackSidsToKeep': primaryTrackSidsToKeep,
    },
  );
  Future<ApiResponse> respondToMicroMicInvite(
    String id,
    String inviteId,
    bool accept,
  ) => http.request(
    'POST',
    _room(id, ['stage', 'invite', 'respond']),
    body: {'id': inviteId, 'accept': accept},
  );
  Future<ApiResponse> vote(String id, String pollId, String choice) =>
      http.request(
        'POST',
        _room(id, ['activity', 'poll', 'vote']),
        body: {'id': pollId, 'choice': choice},
      );
  Future<ApiResponse> participants(String id) =>
      http.request('GET', _room(id, ['participants']));
  Future<ApiResponse> kickParticipant(String id, String member) =>
      http.request('DELETE', _room(id, ['participants', member]));
  Future<ApiResponse> audience(String id, {String? cursor, String? query}) =>
      http.request(
        'GET',
        _room(id, ['participants', 'audience']),
        query: cursor == null && query == null
            ? null
            : {'cursor': ?cursor, 'query': ?query},
      );
  Future<ApiResponse> comments(String id) =>
      http.request('GET', _room(id, ['comments']));
  Future<ApiResponse> raiseHand(String id, bool enabled) => http.request(
    enabled ? 'POST' : 'DELETE',
    _room(id, ['stage', 'raise-hand']),
  );
  Future<ApiResponse> leaveStage(String id) =>
      http.request('POST', _room(id, ['stage', 'leave']));
  Future<ApiResponse> closeRoom(String id) =>
      http.request('DELETE', _room(id, []));
  Future<ApiResponse> keepalive(String id) =>
      http.request('POST', _room(id, ['keepalive']));
  Future<ApiResponse> inviteToChat(
    String roomId, {
    required String targetUserId,
    required String conversationId,
    required String clientMessageId,
  }) => http.request(
    'POST',
    _room(roomId, ['chat-invites']),
    body: {
      'targetUserId': targetUserId,
      'conversationId': conversationId,
      'clientMessageId': clientMessageId,
    },
  );

  Future<ApiResponse> inviteToRoom(String id, String targetUserId) =>
      http.request(
        'POST',
        _room(id, ['invites']),
        body: {'targetUserId': targetUserId},
      );
  Future<ApiResponse> transferHost(String id, String member) => http.request(
    'POST',
    _room(id, ['transfer-host']),
    body: {'toUserId': member},
  );
}
