import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _snapshot({
  String hostId = 'host',
  String role = 'HOST',
}) => {
  'role': role,
  'isModerator': false,
  'room': {
    'id': 'room-1',
    'title': 'Practice',
    'topic': '',
    'hostId': hostId,
    'targetLanguage': 'ar',
    'nativeLanguage': 'en',
    'maxStageSeats': 4,
    'participantCount': 3,
    'host': {'userId': hostId, 'displayName': hostId},
  },
  'snapshot': {
    'speakers': [
      {'userId': 'host', 'displayName': 'Host'},
      {'userId': 'sam', 'displayName': 'Sam'},
    ],
    'moderators': [],
    'hostMuted': [],
    'handRaiseProfiles': [],
    'handRaiseQueue': [],
    'pendingInvites': [],
    'audience': {
      'audiencePreview': [
        {'userId': 'guest', 'displayName': 'Guest'},
      ],
    },
    'chat': {
      'comments': [],
      'topic': null,
      'muted': false,
      'mutedUsers': [],
      'reactions': [],
    },
    'engagement': {},
  },
};

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);

  @override
  bool get connected => true;
}

void main() {
  test('host transfer sends the authenticated active participant ID', () async {
    late http.Request request;
    final api = RoomApi(
      ApiClient(
        origin: Uri.https('rooms.test'),
        client: MockClient((value) async {
          request = value;
          return http.Response('', 204);
        }),
        accessToken: () async => 'token',
      ),
    );

    final result = await api.transferHost('room-1', 'sam');

    expect(result.status, 204);
    expect(request.method, 'POST');
    expect(request.url.path, '/api/v1/voice-rooms/room-1/transfer-host');
    expect(request.headers['authorization'], 'Bearer token');
    expect(jsonDecode(request.body), {'toUserId': 'sam'});
  });

  test(
    'a lost transfer response reconciles the new host from the snapshot',
    () async {
      var hostId = 'host';
      var role = 'HOST';
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              if (request.method == 'POST') {
                hostId =
                    (jsonDecode(request.body)
                            as Map<String, dynamic>)['toUserId']
                        as String;
                role = 'SPEAKER';
                return http.Response('unavailable', 503);
              }
              return http.Response(
                jsonEncode(_snapshot(hostId: hostId, role: role)),
                200,
              );
            }),
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room-1';
      addTearDown(voice.dispose);
      await voice.refresh();

      expect(await voice.transferHost('sam'), isTrue);
      expect(voice.joined!.hostId, 'sam');
      expect(voice.joined!.role, 'SPEAKER');
      expect(voice.error, isNull);
    },
  );

  test('a denied transfer keeps current host permissions', () async {
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((request) async {
            if (request.method == 'POST') return http.Response('', 403);
            return http.Response(jsonEncode(_snapshot()), 200);
          }),
          accessToken: () async => 'token',
        ),
      ),
    )..roomId = 'room-1';
    addTearDown(voice.dispose);
    await voice.refresh();

    expect(await voice.transferHost('sam'), isFalse);
    expect(voice.joined!.hostId, 'host');
    expect(voice.joined!.role, 'HOST');
    expect(voice.fresh, isTrue);
    expect(voice.error, isA<ApiFailure>());
  });

  testWidgets('host handoff is confirmed and the room refreshes its role', (
    tester,
  ) async {
    var hostId = 'host';
    var role = 'HOST';
    final requests = <String>[];
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((request) async {
            requests.add('${request.method} ${request.url.path}');
            if (request.method == 'POST') {
              hostId =
                  (jsonDecode(request.body) as Map<String, dynamic>)['toUserId']
                      as String;
              role = 'SPEAKER';
              return http.Response('', 204);
            }
            return http.Response(
              jsonEncode(_snapshot(hostId: hostId, role: role)),
              200,
            );
          }),
          accessToken: () async => 'token',
        ),
      ),
    )..roomId = 'room-1';
    addTearDown(voice.dispose);
    await voice.refresh();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: voice,
            builder: (context, _) => StageSpeakers(
              voice: voice,
              room: voice.joined!,
              currentUserId: 'host',
            ),
          ),
        ),
      ),
    );

    Future<void> chooseHost() async {
      if (find.byTooltip('Manage Sam').evaluate().isEmpty) {
        await tester.tap(
          find.byKey(const ValueKey('room-speaker-profile-sam')),
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Manage Sam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make host'));
      await tester.pumpAndSettle();
    }

    await chooseHost();
    expect(
      find.text(
        'Sam will get host controls. You will no longer be able to manage the room. Continue?',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(requests, ['GET /api/v1/voice-rooms/room-1/participants/snapshot']);

    await chooseHost();
    await tester.tap(find.widgetWithText(FilledButton, 'Make host'));
    await tester.pumpAndSettle();

    expect(voice.joined!.hostId, 'sam');
    expect(voice.joined!.role, 'SPEAKER');
    expect(requests, [
      'GET /api/v1/voice-rooms/room-1/participants/snapshot',
      'POST /api/v1/voice-rooms/room-1/transfer-host',
      'GET /api/v1/voice-rooms/room-1/participants/snapshot',
    ]);
    expect(find.text('Sam is now host.'), findsOneWidget);
  });
}
