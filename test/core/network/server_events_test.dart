import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';

void main() {
  test(
    'SSE requests use DPoP headers for the event URL and GET method',
    () async {
      Uri? signedUri;
      String? signedMethod;
      final transport = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/notifications/stream');
        expect(request.headers['authorization'], 'DPoP test-token');
        expect(request.headers['dpop'], 'event-proof');
        expect(request.headers['last-event-id'], 'event-7');
        return http.Response(
          '',
          200,
          headers: {'content-type': 'text/event-stream'},
        );
      });
      addTearDown(transport.close);
      final api = ApiClient(
        origin: Uri.parse('https://example.test'),
        client: transport,
        accessToken: () async => 'test-token',
        requestHeaders: (uri, method) async {
          signedUri = uri;
          signedMethod = method;
          return {'authorization': 'DPoP test-token', 'DPoP': 'event-proof'};
        },
      );

      await openEvents(api, transport, [
        'notifications',
        'stream',
      ], lastId: 'event-7').toList();

      expect(
        signedUri,
        Uri.parse('https://example.test/api/v1/notifications/stream'),
      );
      expect(signedMethod, 'GET');
    },
  );

  test('SSE requests preserve the selected target language', () async {
    final transport = MockClient((request) async {
      expect(request.url.queryParameters, {'targetLanguage': 'fr'});
      return http.Response(
        '',
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    });
    addTearDown(transport.close);
    final api = ApiClient(
      origin: Uri.parse('https://example.test'),
      client: transport,
      accessToken: () async => 'test-token',
    );

    await openEvents(
      api,
      transport,
      ['voice-rooms', 'feed'],
      query: {'targetLanguage': 'fr'},
    ).toList();
  });
}
