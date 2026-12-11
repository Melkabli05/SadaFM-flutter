import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class PeopleApi {
  const PeopleApi(this.http);
  final ApiClient http;
  Future<ApiResponse> search(String query, {int size = 20}) {
    if (query.runes.length > 50 || size < 1 || size > 50)
      throw ArgumentError('Invalid search');
    return http.request(
      'GET',
      ['users', 'search'],
      query: {'q': query, 'size': '$size'},
    );
  }
}
