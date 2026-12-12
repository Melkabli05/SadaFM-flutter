import 'package:sadafm_mobile/core/network/api_client.dart';

class PresenceApi {
  const PresenceApi(this.http);
  final ApiClient http;
  Future<ApiResponse> presence(String userId) =>
      http.request('GET', ['voice-rooms', 'presence', userId]);

  Future<ApiResponse> batchPresence(List<String> userIds) {
    if (userIds.isEmpty || userIds.length > 500) {
      throw ArgumentError('Presence lookup requires 1–500 user IDs.');
    }
    return http.request(
      'POST',
      ['voice-rooms', 'presence', 'batch'],
      body: {'userIds': userIds},
    );
  }
}
