import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class PreferencesApi {
  const PreferencesApi(this.http);
  final ApiClient http;
  Future<ApiResponse> preferences({String? etag}) =>
      http.request('GET', ['users', 'me', 'preferences'], etag: etag);
}
