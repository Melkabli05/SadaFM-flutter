import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';

class ProfileApi {
  const ProfileApi(this.http);
  final ApiClient http;
  Future<ApiResponse> me() => http.request('GET', ['users', 'me']);
  Future<ApiResponse> deleteMe() => http.request('DELETE', ['users', 'me']);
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

  Future<ApiResponse> edit(
    String name,
    String bio, {
    String? username,
    ProfileDetails? details,
  }) => http.request(
    'PATCH',
    ['users', 'me'],
    body: {
      'displayName': name,
      'bio': bio,
      'username': ?username,
      if (details != null) ...details.toJson(),
    },
  );
  Future<ApiResponse> uploadAvatar(List<int> bytes, String contentType) =>
      http.request(
        'PUT',
        ['users', 'me', 'avatar'],
        bodyBytes: bytes,
        contentType: contentType,
      );
  Future<ApiResponse> addLearning(
    String code, {
    String proficiencyLevel = 'BEGINNER',
  }) => http.request(
    'POST',
    ['users', 'me', 'languages'],
    body: {
      'languageCode': code,
      'languageType': 'LEARNING',
      'proficiencyLevel': proficiencyLevel,
    },
  );
  Future<ApiResponse> removeLearning(String code) =>
      http.request('DELETE', ['users', 'me', 'languages', code]);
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

  Future<bool> isUsernameAvailable(String username) async {
    final response = await usernameAvailable(username);
    final data = response.data;
    if (data is! Map<String, dynamic> ||
        data['username'] != username ||
        data['available'] is! bool) {
      throw const FormatException('Invalid username availability response');
    }
    return data['available'] as bool;
  }

  Future<ApiResponse> languages({String id = 'me'}) =>
      http.request('GET', ['users', id, 'languages']);
  Future<ApiResponse> social(String id) =>
      http.request('GET', ['users', id, 'social']);
}
