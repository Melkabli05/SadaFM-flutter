import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class RoomApi {
  const RoomApi(this.http);
  final ApiClient http;
  List<String> _room(String id, List<String> suffix) => [
    'voice-rooms',
    id,
    ...suffix,
  ];
  Future<ApiResponse> room(String id) =>
      http.request('GET', _room(id, []), query: {'expand': 'speakers'});
  Future<ApiResponse> snapshot(String id) =>
      http.request('GET', _room(id, ['participants', 'snapshot']));
  Future<ApiResponse> participants(String id) =>
      http.request('GET', _room(id, ['participants']));
  Future<ApiResponse> audience(String id, {String? cursor}) => http.request(
    'GET',
    _room(id, ['participants', 'audience']),
    query: cursor == null ? null : {'cursor': cursor},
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
}
