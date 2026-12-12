import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/discovery/data/discovery_api.dart';
import 'package:sadafm_mobile/features/settings/data/preferences_api.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';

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
  test('uses fresh DPoP headers for the resolved method and URL', () async {
    Uri? signedUri;
    String? signedMethod;
    var tokenRead = false;
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/users/me');
      expect(request.headers['authorization'], 'DPoP test-token');
      expect(request.headers['dpop'], 'proof-for-this-request');
      return http.Response('{}', 200);
    });
    addTearDown(client.close);
    final authenticatedApi = ApiClient(
      origin: Uri.parse('https://example.test'),
      client: client,
      accessToken: () async {
        tokenRead = true;
        return 'test-token';
      },
      requestHeaders: (uri, method) async {
        signedUri = uri;
        signedMethod = method;
        return {
          'authorization': 'DPoP test-token',
          'DPoP': 'proof-for-this-request',
        };
      },
    );

    await authenticatedApi.request('get', ['users', 'me']);

    expect(signedUri, Uri.parse('https://example.test/api/v1/users/me'));
    expect(signedMethod, 'GET');
    expect(tokenRead, isFalse);
  });
  test('ETag conditional GET handles 304', () async {
    final client = MockClient((r) async {
      expect(r.headers['if-none-match'], '"v1"');
      return http.Response('', 304);
    });
    addTearDown(client.close);
    final response = await PreferencesApi(api(client))
        .preferences(etag: '"v1"');
    expect(response.status, 304);
    expect(response.etag, '"v1"');
    expect(response.data, isNull);
  });
  test(
    'reset preferences uses authenticated DELETE and reads defaults',
    () async {
      final client = MockClient((r) async {
        expect(r.method, 'DELETE');
        expect(r.url.path, '/api/v1/users/me/preferences');
        expect(r.headers['authorization'], 'Bearer test-token');
        expect(r.bodyBytes, isEmpty);
        return http.Response(
          '{"theme":"SYSTEM","uiLanguage":"en","privacy":{"allowRoomInvites":"EVERYONE","showOnlineStatus":true},"notifications":{"hostWentLive":true,"roomDirectInvite":true,"commentMentions":true,"newFollower":true}}',
          200,
          headers: {'etag': '"defaults"'},
        );
      });
      addTearDown(client.close);

      final response = await PreferencesApi(api(client)).reset();

      expect(response.status, 200);
      expect(response.etag, '"defaults"');
      expect((response.data as Map<String, dynamic>)['theme'], 'SYSTEM');
    },
  );
  test('per-follow live alerts read mute state and patch it', () async {
    final requests = <http.Request>[];
    final client = MockClient((r) async {
      requests.add(r);
      if (r.method == 'GET') return http.Response('{"muted":false}', 200);
      return http.Response('', 204);
    });
    addTearDown(client.close);
    final connections = ConnectionsApi(api(client));

    expect(
      ((await connections.liveNotifications('hana')).data
          as Map<String, dynamic>)['muted'],
      isFalse,
    );
    final update = await connections.updateLiveNotifications(
      'hana',
      muted: true,
    );

    expect(requests[0].method, 'GET');
    expect(
      requests[0].url.path,
      '/api/v1/users/hana/follow/live-notifications',
    );
    expect(requests[1].method, 'PATCH');
    expect(requests[1].headers['authorization'], 'Bearer test-token');
    expect(requests[1].body, '{"muted":true}');
    expect(update.status, 204);
  });
  test(
    'avatar uploads raw image bytes to the authenticated user route',
    () async {
      final image = [0xff, 0xd8, 0xff, 0xd9];
      final client = MockClient((r) async {
        expect(r.method, 'PUT');
        expect(r.url.path, '/api/v1/users/me/avatar');
        expect(r.headers['authorization'], 'Bearer test-token');
        expect(r.headers['content-type'], 'image/jpeg');
        expect(r.bodyBytes, image);
        return http.Response('{"avatarUrl":"/api/v1/users/me/avatar/2"}', 200);
      });
      addTearDown(client.close);

      final response = await ProfileApi(api(client))
          .uploadAvatar(image, 'image/jpeg');

      expect(response.status, 200);
      expect(
        (response.data as Map<String, dynamic>)['avatarUrl'],
        isA<String>(),
      );
    },
  );
  test('owner and public language reads parse proficiency levels', () async {
    final paths = <String>[];
    final client = MockClient((r) async {
      paths.add(r.url.path);
      return http.Response(
        '{"userId":"member","nativeLanguages":["en"],"learningLanguages":[{"languageCode":"fr","proficiencyLevel":"FLUENT"}]}',
        200,
      );
    });
    addTearDown(client.close);
    final profile = ProfileApi(api(client));

    final owner = LanguageMatrix.fromJson(
      (await profile.languages()).data as Map<String, dynamic>,
    );
    final public = LanguageMatrix.fromJson(
      (await profile.languages(id: 'member')).data as Map<String, dynamic>,
    );

    expect(paths, [
      '/api/v1/users/me/languages',
      '/api/v1/users/member/languages',
    ]);
    expect(owner.nativeLanguages, ['en']);
    expect(owner.learningLanguages.single.languageCode, 'fr');
    expect(owner.learningLanguages.single.proficiencyLevel, 'FLUENT');
    expect(public.learningLanguages.single.proficiencyLevel, 'FLUENT');
  });
  test(
    'language changes set a server level and delete only a listed code',
    () async {
      final client = MockClient((r) async {
        if (r.method == 'POST') {
          expect(r.url.path, '/api/v1/users/me/languages');
          expect(
            r.body,
            '{"languageCode":"fr","languageType":"LEARNING","proficiencyLevel":"FLUENT"}',
          );
          return http.Response(
            '{"userId":"member","nativeLanguages":["en"],"learningLanguages":[{"languageCode":"fr","proficiencyLevel":"FLUENT"}]}',
            200,
          );
        }
        expect(r.method, 'DELETE');
        expect(r.url.path, '/api/v1/users/me/languages/fr');
        expect(r.bodyBytes, isEmpty);
        return http.Response(
          '{"userId":"member","nativeLanguages":["en"],"learningLanguages":[]}',
          200,
        );
      });
      addTearDown(client.close);
      final profile = ProfileApi(api(client));

      await profile.addLearning('fr', proficiencyLevel: 'FLUENT');
      final removed = LanguageMatrix.fromJson(
        (await profile.removeLearning('fr')).data as Map<String, dynamic>,
      );

      expect(removed.learningLanguages, isEmpty);
      expect(removed.nativeLanguages, ['en']);
    },
  );
  test('owner account deletion sends an authenticated DELETE', () async {
    final client = MockClient((r) async {
      expect(r.method, 'DELETE');
      expect(r.url.path, '/api/v1/users/me');
      expect(r.headers['authorization'], 'Bearer test-token');
      expect(r.bodyBytes, isEmpty);
      return http.Response('', 204);
    });
    addTearDown(client.close);

    final response = await ProfileApi(api(client)).deleteMe();

    expect(response.status, 204);
    expect(response.data, isNull);
  });
  test(
    'username availability and profile edits use the user service contract',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((r) async {
        requests.add(r);
        if (r.method == 'GET') {
          return http.Response(
            '{"username":"salma.languages","available":true}',
            200,
          );
        }
        return http.Response(
          '{"id":"member","username":"salma.languages","displayName":"Salma","nativeLanguage":"fr","learningLanguages":[],"bio":""}',
          200,
        );
      });
      addTearDown(client.close);
      final profile = ProfileApi(api(client));

      expect(await profile.isUsernameAvailable('salma.languages'), isTrue);
      await profile.edit('Salma', '', username: 'salma.languages');

      expect(requests[0].method, 'GET');
      expect(requests[0].url.path, '/api/v1/users/username-available');
      expect(requests[0].url.queryParameters, {'username': 'salma.languages'});
      expect(requests[1].method, 'PATCH');
      expect(requests[1].url.path, '/api/v1/users/me');
      expect(requests[1].headers['authorization'], 'Bearer test-token');
      expect(
        requests[1].body,
        '{"displayName":"Salma","bio":"","username":"salma.languages"}',
      );
    },
  );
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
  test('local HTTP is restricted to the opted-in loopback proxy', () {
    final client = MockClient((r) async => http.Response('', 200));
    addTearDown(client.close);

    expect(
      () => ApiClient(
        origin: Uri.parse('http://127.0.0.1:4200'),
        client: client,
        accessToken: () async => 'token',
      ),
      throwsArgumentError,
    );
    expect(
      () => ApiClient(
        origin: Uri.parse('http://127.0.0.1:8081'),
        client: client,
        accessToken: () async => 'token',
        allowLocalDevelopmentHttp: true,
      ),
      throwsArgumentError,
    );
    expect(
      ApiClient(
        origin: Uri.parse('http://127.0.0.1:4200'),
        client: client,
        accessToken: () async => 'token',
        allowLocalDevelopmentHttp: true,
      ),
      isA<ApiClient>(),
    );
  });
}
