import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/cursor_query.dart';

/// Authenticated room listing with the service's keyset cursor parameters.
class DiscoveryApi {
  const DiscoveryApi(this.http);
  final ApiClient http;
  Future<ApiResponse> rooms({
    String? language,
    int size = 20,
    String? afterCreatedAt,
    String? afterId,
  }) => http.request(
    'GET',
    ['voice-rooms'],
    query: {
      ...cursorQuery(size, 100, afterCreatedAt, afterId),
      'targetLanguage': ?language,
      'expand': 'speakers',
    },
  );
}
