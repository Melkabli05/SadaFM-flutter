import 'package:sadafm_mobile/core/network/api_client.dart';

class PeopleApi {
  const PeopleApi(this.http);
  final ApiClient http;
  Future<ApiResponse> matches({
    String? nativeLanguage,
    String? learningLanguage,
    String? afterTime,
    String? afterId,
  }) => http.request(
    'GET',
    ['users', 'matchmaking'],
    query: {
      'size': '20',
      'nativeLang': ?nativeLanguage,
      'learningLang': ?learningLanguage,
      'afterCreatedAt': ?afterTime,
      'afterId': ?afterId,
    },
  );

  Future<ApiResponse> explore({
    String? query,
    String? spokenLanguage,
    String? learningLanguage,
    String? afterTime,
    String? afterId,
  }) => http.request(
    'GET',
    ['users', 'explore'],
    query: {
      'size': '20',
      'q': ?query,
      'spokenLang': ?spokenLanguage,
      'learningLang': ?learningLanguage,
      'afterCreatedAt': ?afterTime,
      'afterId': ?afterId,
    },
  );
  Future<ApiResponse> search(String query, {int size = 20}) {
    if (query.runes.length > 50 || size < 1 || size > 50) {
      throw ArgumentError('Invalid search');
    }
    return http.request(
      'GET',
      ['users', 'search'],
      query: {'q': query, 'size': '$size'},
    );
  }
}
