import 'package:sadafm_mobile/core/network/api_client.dart';

/// Route adapter; response DTOs remain unverified.
class EngagementApi {
  const EngagementApi(this.http);
  final ApiClient http;
  List<String> _room(String id, List<String> suffix) => [
    'voice-rooms',
    id,
    ...suffix,
  ];
  Future<ApiResponse> start(String id, Map<String, Object> fields) =>
      http.request('POST', _room(id, ['activity']), body: fields);
  Future<ApiResponse> openPoll(
    String id,
    String question,
    String a,
    String b,
  ) => http.request(
    'POST',
    _room(id, ['activity', 'poll']),
    body: {'question': question, 'optionA': a, 'optionB': b},
  );
  Future<ApiResponse> closeCurrentPoll(String id, String poll) => http.request(
    'DELETE',
    _room(id, ['activity', 'poll']),
    body: {'id': poll},
  );
  Future<ApiResponse> guess(String id, String round, int choice) =>
      http.request(
        'POST',
        _room(id, ['activity', 'guess']),
        body: {'id': round, 'choice': choice},
      );
  Future<ApiResponse> reveal(String id, String round) => http.request(
    'POST',
    _room(id, ['activity', 'reveal']),
    body: {'id': round},
  );
  Future<ApiResponse> nextTurn(String id, String round) => http.request(
    'POST',
    _room(id, ['activity', 'next-turn']),
    body: {'id': round},
  );
  Future<ApiResponse> advanceWordChain(String id, String activityId) =>
      http.request(
        'POST',
        _room(id, ['activity', 'word-chain', 'next']),
        body: {'id': activityId},
      );
  Future<ApiResponse> stopWordChain(String id, String activityId) =>
      http.request(
        'POST',
        _room(id, ['activity', 'word-chain', 'stop']),
        body: {'id': activityId},
      );
  Future<ApiResponse> hint(String id, String round) => http.request(
    'POST',
    _room(id, ['activity', 'word-hint']),
    body: {'id': round},
  );
  Future<ApiResponse> wordGuess(String id, String guess) => http.request(
    'POST',
    _room(id, ['activity', 'word-guess']),
    body: {'guess': guess},
  );
  Future<ApiResponse> storyLine(String id, String text) => http.request(
    'POST',
    _room(id, ['activity', 'story-line']),
    body: {'text': text},
  );
  Future<ApiResponse> clearActivity(String id) =>
      http.request('DELETE', _room(id, ['activity']));
  Future<ApiResponse> closePoll(String id) =>
      http.request('DELETE', _room(id, ['activity', 'poll']));
}
