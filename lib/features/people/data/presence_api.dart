import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class PresenceApi {
  const PresenceApi(this.http);
  final ApiClient http;
  Future<ApiResponse> presence(String userId) =>
      http.request('GET', ['voice-rooms', 'presence', userId]);
}
