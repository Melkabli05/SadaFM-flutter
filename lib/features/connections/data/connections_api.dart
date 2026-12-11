import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class ConnectionsApi {
  const ConnectionsApi(this.http);
  final ApiClient http;
  Future<ApiResponse> connections(
    String id, {
    required bool following,
    int page = 0,
    int? size,
  }) => http.request(
    'GET',
    ['users', id, following ? 'following' : 'followers'],
    query: {'page': '$page', if (size != null) 'size': '$size'},
  );
  Future<ApiResponse> follow(String id, bool enabled) =>
      http.request(enabled ? 'POST' : 'DELETE', ['users', id, 'follow']);
  Future<ApiResponse> liveNotifications(String id) =>
      http.request('GET', ['users', id, 'follow', 'live-notifications']);
  Future<ApiResponse> updateLiveNotifications(
    String id, {
    required bool muted,
  }) => http.request(
    'PATCH',
    ['users', id, 'follow', 'live-notifications'],
    body: {'muted': muted},
  );
  Future<ApiResponse> block(String id, bool enabled) =>
      http.request(enabled ? 'POST' : 'DELETE', ['users', id, 'block']);
  Future<ApiResponse> blocks() =>
      http.request('GET', ['users', 'me', 'blocks']);
}
