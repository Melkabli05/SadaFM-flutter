import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _room({
  String title = 'Practice',
  String topic = 'Travel',
  int seats = 6,
}) => {
  'id': 'room-1',
  'title': title,
  'topic': topic,
  'hostId': 'host',
  'targetLanguage': 'ar',
  'nativeLanguage': 'en',
  'maxStageSeats': seats,
  'status': 'ACTIVE',
  'createdAt': '2026-12-11T00:00:00Z',
  'speakers': ['host'],
  'participantCount': 2,
  'handRaiseCount': 0,
  'host': {'userId': 'host', 'displayName': 'Host'},
};

Map<String, dynamic> _snapshot({
  String title = 'Practice',
  String topic = 'Travel',
  int seats = 6,
}) => {
  'role': 'HOST',
  'isModerator': false,
  'room': _room(title: title, topic: topic, seats: seats),
  'snapshot': {
    'speakers': [
      {'userId': 'host', 'displayName': 'Host'},
    ],
    'moderators': [],
    'hostMuted': [],
    'handRaiseProfiles': [],
    'handRaiseQueue': [],
    'pendingInvites': [],
    'audience': {'audiencePreview': []},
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
  test('room settings and close use authenticated service contracts', () async {
    final requests = <http.Request>[];
    final api = RoomApi(
      ApiClient(
        origin: Uri.https('rooms.test'),
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('', 204);
        }),
        accessToken: () async => 'token',
      ),
    );

    await api.updateSettings(
      'room-1',
      title: 'Updated',
      topic: '',
      maxStageSeats: 8,
    );
    await api.closeRoom('room-1');

    expect(requests.map((request) => request.method), ['PATCH', 'DELETE']);
    expect(requests.map((request) => request.url.path), [
      '/api/v1/voice-rooms/room-1',
      '/api/v1/voice-rooms/room-1',
    ]);
    expect(requests.first.headers['authorization'], 'Bearer token');
    expect(jsonDecode(requests.first.body), {
      'title': 'Updated',
      'topic': '',
      'maxStageSeats': 8,
    });
  });

  test(
    'room settings reconcile a committed update with a lost response',
    () async {
      var title = 'Practice';
      var topic = 'Travel';
      var seats = 6;
      final methods = <String>[];
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              methods.add('${request.method} ${request.url.path}');
              if (request.method == 'PATCH') {
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                title = body['title'] as String;
                topic = body['topic'] as String;
                seats = body['maxStageSeats'] as int;
                return http.Response('unavailable', 503);
              }
              if (request.method == 'GET' &&
                  request.url.path.endsWith('/participants/snapshot')) {
                return http.Response(
                  jsonEncode(
                    _snapshot(title: title, topic: topic, seats: seats),
                  ),
                  200,
                );
              }
              if (request.method == 'GET') {
                return http.Response(
                  jsonEncode(_room(title: title, topic: topic, seats: seats)),
                  200,
                );
              }
              return http.Response('', 404);
            }),
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room-1';
      addTearDown(voice.dispose);
      await voice.refresh();

      await voice.updateRoomSettings(
        title: 'New practice',
        topic: 'First conversations',
        maxStageSeats: 8,
      );

      expect(voice.joined!.room.title, 'New practice');
      expect(voice.joined!.room.topic, 'First conversations');
      expect(voice.joined!.maxStageSeats, 8);
      expect(methods, contains('PATCH /api/v1/voice-rooms/room-1'));
      expect(methods, contains('GET /api/v1/voice-rooms/room-1'));
    },
  );

  test(
    'room settings do not report success when the server rejected them',
    () async {
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              if (request.method == 'PATCH') return http.Response('', 403);
              if (request.url.path.endsWith('/participants/snapshot')) {
                return http.Response(jsonEncode(_snapshot()), 200);
              }
              return http.Response(jsonEncode(_room()), 200);
            }),
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room-1';
      addTearDown(voice.dispose);
      await voice.refresh();

      await expectLater(
        voice.updateRoomSettings(
          title: 'Rejected',
          topic: 'Not saved',
          maxStageSeats: 10,
        ),
        throwsA(isA<ApiFailure>()),
      );

      expect(voice.joined!.room.title, 'Practice');
      expect(voice.joined!.room.topic, 'Travel');
      expect(voice.joined!.maxStageSeats, 6);
      expect(voice.fresh, isTrue);
    },
  );

  test(
    'room close reconciles a committed close before releasing the session',
    () async {
      var active = true;
      final methods = <String>[];
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              methods.add('${request.method} ${request.url.path}');
              if (request.method == 'DELETE') {
                active = false;
                return http.Response('unavailable', 503);
              }
              if (request.url.path.endsWith('/participants/snapshot')) {
                return http.Response(jsonEncode(_snapshot()), 200);
              }
              if (active) return http.Response(jsonEncode(_room()), 200);
              return http.Response(
                jsonEncode({
                  'type': 'urn:SadaFM:live-communication:problem:voice-room-not-found',
                }),
                404,
                headers: {'content-type': 'application/problem+json'},
              );
            }),
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room-1';
      addTearDown(voice.dispose);
      voice.draft = 'unsent';
      await voice.refresh();

      await voice.closeRoom();

      expect(voice.roomId, isNull);
      expect(voice.joined, isNull);
      expect(voice.draft, isEmpty);
      expect(methods, contains('DELETE /api/v1/voice-rooms/room-1'));
      expect(methods, contains('GET /api/v1/voice-rooms/room-1'));
    },
  );

  test(
    'failed close keeps an active host session available for retry',
    () async {
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              if (request.method == 'DELETE') return http.Response('', 403);
              if (request.url.path.endsWith('/participants/snapshot')) {
                return http.Response(jsonEncode(_snapshot()), 200);
              }
              return http.Response(jsonEncode(_room()), 200);
            }),
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room-1';
      addTearDown(voice.dispose);
      await voice.refresh();

      await expectLater(voice.closeRoom(), throwsA(isA<ApiFailure>()));

      expect(voice.roomId, 'room-1');
      expect(voice.joined!.role, 'HOST');
      expect(voice.fresh, isTrue);
    },
  );

  testWidgets('host edits room details from a compact Arabic dark sheet', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    String? savedTitle;
    String? savedTopic;
    int? savedSeats;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: ThemeData.dark(useMaterial3: true),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  useSafeArea: true,
                  isScrollControlled: true,
                  builder: (_) => RoomHostSettingsSheet(
                    room: JoinedRoom.fromJson(_snapshot()),
                    onSave: (title, topic, seats) async {
                      savedTitle = title;
                      savedTopic = topic;
                      savedSeats = seats;
                    },
                    onClose: () async {},
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('room-settings-title')),
      'محادثة جديدة',
    );
    await tester.enterText(
      find.byKey(const ValueKey('room-settings-topic')),
      'التعارف',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('room-settings-seats')),
    );
    await tester.tap(find.byKey(const ValueKey('room-settings-seats')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('room-settings-save')),
    );
    await tester.tap(find.byKey(const ValueKey('room-settings-save')));
    await tester.pumpAndSettle();

    expect(savedTitle, 'محادثة جديدة');
    expect(savedTopic, 'التعارف');
    expect(savedSeats, 8);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ending a room asks before disconnecting everyone', (
    tester,
  ) async {
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  useSafeArea: true,
                  isScrollControlled: true,
                  builder: (_) => RoomHostSettingsSheet(
                    room: JoinedRoom.fromJson(_snapshot()),
                    onSave: (_, _, _) async {},
                    onClose: () async => closed = true,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-settings-close')));
    await tester.pumpAndSettle();
    expect(find.text('End this room?'), findsOneWidget);
    expect(closed, isFalse);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(closed, isFalse);
    expect(find.text('Room settings'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('room-settings-close')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'End room'));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(find.text('Room settings'), findsNothing);
  });

  testWidgets('a failed room edit keeps the draft for a retry', (tester) async {
    var attempts = 0;
    final title = find.byKey(const ValueKey('room-settings-title'));
    final save = find.byKey(const ValueKey('room-settings-save'));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  useSafeArea: true,
                  isScrollControlled: true,
                  builder: (_) => RoomHostSettingsSheet(
                    room: JoinedRoom.fromJson(_snapshot()),
                    onSave: (_, _, _) async {
                      attempts++;
                      if (attempts == 1) throw const ApiFailure(503);
                    },
                    onClose: () async {},
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(title, 'Saved for retry');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Room settings could not be saved. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextFormField>(title).controller!.text,
      'Saved for retry',
    );

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Room settings'), findsNothing);
  });
}
