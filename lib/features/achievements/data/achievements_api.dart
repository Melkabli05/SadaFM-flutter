import 'package:sadafm_mobile/core/network/api_client.dart';

class AchievementsApi {
  const AchievementsApi(this.http);
  final ApiClient http;
  Future<ApiResponse> progress() =>
      http.request('GET', ['engagement-gamification', 'me']);
}
