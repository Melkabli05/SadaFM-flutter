import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class AchievementsApi {
  const AchievementsApi(this.http);
  final ApiClient http;
  Future<ApiResponse> progress() =>
      http.request('GET', ['engagement-gamification', 'me']);
}
