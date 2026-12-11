import 'package:sadafm_mobile/core/network/api_client.dart';

class PreferencesApi {
  const PreferencesApi(this.http);
  final ApiClient http;
  Future<ApiResponse> update(Map<String, Object?> changes) => http.request(
    'PATCH',
    ['users', 'me', 'preferences'],
    body: changes,
    mergePatch: true,
  );
  Future<ApiResponse> preferences({String? etag}) =>
      http.request('GET', ['users', 'me', 'preferences'], etag: etag);
  Future<ApiResponse> reset() =>
      http.request('DELETE', ['users', 'me', 'preferences']);
}
