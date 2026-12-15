import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';
import 'package:sadafm_mobile/features/profile/models/profile_creation.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';

void main() {
  test('room feed decodes split UTF-8 and drops incomplete events', () async {
    final bytes = utf8.encode(
      'id: 20\r\nevent: notification\r\ndata: مرحبا\r\ndata: test\r\n\r\n: ping\n\ndata: unfinished',
    );
    final events = await decodeEvents(
      Stream.fromIterable([
        for (final b in bytes) [b],
      ]),
    ).toList();
    expect(events.length, 1);
    expect(events.single.name, 'notification');
    expect(events.single.id, '20');
    expect(events.single.data, 'مرحبا\ntest');
  });
  test('reconnected snapshot replaces closed rooms and reconciles counts', () {
    final directory = RoomDirectory();
    Map<String, dynamic> room(String id) => {
      'id': id,
      'title': id,
      'targetLanguage': 'ar',
      'participantCount': 1,
    };
    expect(
      () => directory.apply({
        'type': 'ROOM_STATS',
        'roomId': 'x',
        'live': {'participantCount': 1},
      }),
      throwsFormatException,
    );
    directory.apply({
      'type': 'SNAPSHOT',
      'rooms': [room('first')],
    });
    expect(
      directory
          .apply({
            'type': 'ROOM_STATS',
            'roomId': 'first',
            'live': {'participantCount': 4},
          })!
          .rooms
          .single
          .count,
      4,
    );
    expect(
      directory
          .apply({
            'type': 'SNAPSHOT',
            'rooms': [room('second')],
          })!
          .rooms
          .single
          .id,
      'second',
    );
    expect(
      directory.apply({'type': 'ROOM_CLOSED', 'roomId': 'second'})!.rooms,
      isEmpty,
    );
  });
  test(
    'missing profile is distinguished from a wrong service origin',
    () async {
      final container = ProviderContainer(
        overrides: [
          userClientProvider.overrideWithValue(
            ApiClient(
              origin: Uri.https('account.test'),
              client: MockClient((_) async => http.Response('Not found', 404)),
              accessToken: () async => 'token',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await expectLater(
        container.read(memberProfileProvider.future),
        throwsA(isA<ApiFailure>()),
      );
    },
  );
  test(
    'profile creation reconciles a lost response without submitting twice',
    () async {
      var writes = 0;
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/users/me');
        if (request.method == 'POST') {
          writes++;
          expect(jsonDecode(request.body), {
            'displayName': 'Sam',
            'nativeLanguage': 'fr',
            'gender': 'FEMALE',
            'learningLanguages': [
              {'languageCode': 'ar', 'proficiencyLevel': 'BEGINNER'},
            ],
          });
          throw http.ClientException('Lost response');
        }
        if (writes == 0) {
          return http.Response(
            '{"type":"urn:SadaFM:user:problem:user-not-found"}',
            404,
          );
        }
        return http.Response(
          jsonEncode({
            'id': 'person',
            'username': 'sam',
            'displayName': 'Sam',
            'nativeLanguage': 'fr',
            'learningLanguages': [
              {'languageCode': 'ar'},
            ],
          }),
          200,
        );
      });
      final container = ProviderContainer(
        overrides: [
          userClientProvider.overrideWithValue(
            ApiClient(
              origin: Uri.https('account.test'),
              client: client,
              accessToken: () async => 'token',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(memberProfileProvider, (_, _) {});
      addTearDown(sub.close);
      expect(await container.read(memberProfileProvider.future), isNull);
      await container
          .read(memberProfileProvider.notifier)
          .create(
            const ProfileCreation(
              name: 'Sam',
              nativeLanguage: 'fr',
              gender: 'FEMALE',
              learning: [LearningLanguageEntry('ar', 'BEGINNER')],
            ),
          );
      expect(writes, 1);
      expect(container.read(memberProfileProvider).requireValue!.id, 'person');
    },
  );
}
