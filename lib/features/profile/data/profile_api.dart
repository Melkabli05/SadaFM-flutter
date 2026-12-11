import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class ProfileApi {
  const ProfileApi(this.http);
  final ApiClient http;
  Future<ApiResponse> me() => http.request('GET', ['users', 'me']);
  Future<ApiResponse> profile(String id) =>
      http.request('GET', ['users', id], query: {'expand': 'socialStats'});
  Future<ApiResponse> usernameAvailable(String username) {
    if (!RegExp(r'^[a-z0-9_.]{3,30}$').hasMatch(username))
      throw ArgumentError('Invalid username');
    return http.request(
      'GET',
      ['users', 'username-available'],
      query: {'username': username},
    );
  }

  Future<ApiResponse> languages({String id = 'me'}) =>
      http.request('GET', ['users', id, 'languages']);
  Future<ApiResponse> social(String id) =>
      http.request('GET', ['users', id, 'social']);
}
