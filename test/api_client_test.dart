import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/discovery/data/discovery_api.dart';
import 'package:sadafm_mobile/features/settings/data/preferences_api.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';

void main() {
  ApiClient api(http.Client client) => ApiClient(
    origin: Uri.parse('https://example.test'),
    client: client,
    accessToken: () async => 'test-token',
  );
  test('authenticated routes and paired cursor', () async {
    final client = MockClient((r) async {
      expect(r.url.path, '/api/v1/voice-rooms');
      expect(r.url.queryParameters, {
        'size': '20',
        'afterCreatedAt': 'time',
        'afterId': 'id',
        'expand': 'speakers',
        'targetLanguage': 'ar',
      });
      expect(r.headers['authorization'], 'Bearer test-token');
      expect(r.followRedirects, isFalse);
      return http.Response('[]', 200);
    });
    addTearDown(client.close);
    expect(
      (await DiscoveryApi(
        api(client),
      ).rooms(language: 'ar', afterCreatedAt: 'time', afterId: 'id')).data,
      [],
    );
    expect(
      () => DiscoveryApi(api(client)).rooms(afterId: 'id'),
      throwsArgumentError,
    );
  });
  test('ETag conditional GET handles 304', () async {
    final client = MockClient((r) async {
      expect(r.headers['if-none-match'], '"v1"');
      return http.Response('', 304);
    });
    addTearDown(client.close);
    final response = await PreferencesApi(
      api(client),
    ).preferences(etag: '"v1"');
    expect(response.status, 304);
    expect(response.etag, '"v1"');
    expect(response.data, isNull);
  });
  test('no retry or false success for denied mutations', () async {
    var count = 0;
    final client = MockClient((r) async {
      count++;
      expect(r.method, 'DELETE');
      return http.Response('{"detail":"private"}', 403);
    });
    addTearDown(client.close);
    await expectLater(
      NotificationsApi(api(client)).clearNotifications(NotificationFilter.live),
      throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 403)),
    );
    expect(count, 1);
  });
  test('insecure origin rejected', () {
    final client = MockClient((r) async => http.Response('', 200));
    addTearDown(client.close);
    expect(
      () => ApiClient(
        origin: Uri.parse('http://example.test'),
        client: client,
        accessToken: () async => 'token',
      ),
      throwsArgumentError,
    );
  });
}
