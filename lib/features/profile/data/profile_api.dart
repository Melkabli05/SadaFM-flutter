import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class ProfileApi {
  const ProfileApi(this.http);
  final ApiClient http;
  Future<ApiResponse> me() => http.request('GET', ['users', 'me']);
  Future<ApiResponse> create(
    String name,
    String nativeLanguage,
    String gender,
    String? learning,
  ) => http.request(
    'POST',
    ['users', 'me'],
    body: {
      'displayName': name,
      'nativeLanguage': nativeLanguage,
      'gender': gender,
      if (learning != null)
        'learningLanguages': [
          {'languageCode': learning},
        ],
    },
  );

  Future<ApiResponse> edit(String name, String bio) => http.request(
    'PATCH',
    ['users', 'me'],
    body: {'displayName': name, 'bio': bio},
  );
  Future<ApiResponse> uploadAvatar(List<int> bytes, String contentType) =>
      http.request(
        'PUT',
        ['users', 'me', 'avatar'],
        bodyBytes: bytes,
        contentType: contentType,
      );
  Future<ApiResponse> addLearning(String code) => http.request(
    'POST',
    ['users', 'me', 'languages'],
    body: {'languageCode': code, 'languageType': 'LEARNING'},
  );
  Future<ApiResponse> profile(String id) =>
      http.request('GET', ['users', id], query: {'expand': 'socialStats'});
  Future<ApiResponse> usernameAvailable(String username) {
    if (!RegExp(r'^[a-z0-9_.]{3,30}$').hasMatch(username)) {
      throw ArgumentError('Invalid username');
    }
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
