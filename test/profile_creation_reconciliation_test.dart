import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/models/profile_creation.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';

const _draft = ProfileCreation(
  name: 'Salma',
  nativeLanguage: 'fr',
  gender: 'FEMALE',
);
const _profile = {
  'id': 'profile-id',
  'username': 'salma',
  'displayName': 'Salma',
  'nativeLanguage': 'fr',
  'learningLanguages': [],
  'socialStats': {'followingCount': 0, 'followerCount': 0},
};

http.Response _missing() =>
    http.Response('{"type":"urn:SadaFM:user:problem:user-not-found"}', 404);

Future<ProviderContainer> _container(
  Future<http.Response> Function(http.Request) handle,
) async {
  final httpClient = MockClient(handle);
  addTearDown(httpClient.close);
  final container = ProviderContainer(
    overrides: [
      userClientProvider.overrideWithValue(
        ApiClient(
          origin: Uri.https('user.test'),
          accessToken: () async => 'token',
          client: httpClient,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  final subscription = container.listen(memberProfileProvider, (_, _) {});
  addTearDown(subscription.close);
  expect(await container.read(memberProfileProvider.future), isNull);
  return container;
}

void main() {
  test(
    'a successful create becomes ready without another profile read',
    () async {
      var reads = 0;
      final context = await _container((request) async {
        if (request.method == 'POST') {
          return http.Response(jsonEncode(_profile), 201);
        }
        reads++;
        return reads == 1 ? _missing() : http.Response('', 503);
      });
      expect(
        await context.read(memberProfileProvider.notifier).create(_draft),
        isTrue,
      );
      expect(
        context.read(memberProfileProvider).requireValue?.id,
        'profile-id',
      );
      expect(reads, 1);
    },
  );

  test('a failed confirmation read is retried before another POST', () async {
    var reads = 0;
    var writes = 0;
    final context = await _container((request) async {
      if (request.method == 'POST') {
        writes++;
        throw http.ClientException('Response lost after commit');
      }
      reads++;
      return switch (reads) {
        1 => _missing(),
        2 => http.Response('', 503),
        _ => http.Response(jsonEncode(_profile), 200),
      };
    });
    final controller = context.read(memberProfileProvider.notifier);
    await expectLater(
      controller.create(_draft),
      throwsA(isA<http.ClientException>()),
    );
    expect(await controller.create(_draft), isTrue);
    expect(context.read(memberProfileProvider).requireValue?.id, 'profile-id');
    expect(writes, 1);
  });

  test('a photo failure does not invalidate the profile', () async {
    var reads = 0;
    final context = await _container((request) async {
      if (request.method == 'POST') {
        return http.Response(jsonEncode(_profile), 201);
      }
      if (request.method == 'PUT') return http.Response('', 503);
      reads++;
      return reads == 1 ? _missing() : http.Response(jsonEncode(_profile), 200);
    });
    final saved = await context
        .read(memberProfileProvider.notifier)
        .create(
          _draft,
          avatar: (bytes: [0xff, 0xd8, 0xff], contentType: 'image/jpeg'),
        );
    expect(saved, isFalse);
    expect(context.read(memberProfileProvider).requireValue?.id, 'profile-id');
  });
}
