import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class EngagementApi {
  const EngagementApi(this.http);
  final ApiClient http;
  List<String> _room(String id, List<String> suffix) => [
    'voice-rooms',
    id,
    ...suffix,
  ];
  Future<ApiResponse> clearActivity(String id) =>
      http.request('DELETE', _room(id, ['activity']));
  Future<ApiResponse> closePoll(String id) =>
      http.request('DELETE', _room(id, ['activity', 'poll']));
}
