import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/solo_room_keepalive.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);

  @override
  bool get connected => true;
}

Map<String, dynamic> _snapshot({
  String role = 'HOST',
  int participantCount = 1,
}) => {
  'role': role,
  'isModerator': false,
  'room': {
    'id': 'room',
    'title': 'Practice',
    'hostId': 'host',
    'targetLanguage': 'ar',
    'participantCount': participantCount,
    'maxStageSeats': 4,
  },
  'snapshot': <String, dynamic>{},
};

void main() {
  testWidgets('solo host can retry Stay live in Arabic at 320px', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var failKeepalive = true;
    var keepaliveCalls = 0;
    final client = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer token');
      if (request.url.path == '/api/v1/voice-rooms/room/keepalive') {
        expect(request.method, 'POST');
        expect(request.bodyBytes, isEmpty);
        keepaliveCalls++;
        return failKeepalive ? http.Response('', 503) : http.Response('', 204);
      }
      if (request.url.path ==
          '/api/v1/voice-rooms/room/participants/snapshot') {
        return http.Response(jsonEncode(_snapshot()), 200);
      }
      return http.Response('', 404);
    });
    final voice =
        _ConnectedVoice(
            RoomApi(
              ApiClient(
                origin: Uri.https('rooms.test'),
                client: client,
                accessToken: () async => 'token',
              ),
            ),
          )
          ..roomId = 'room'
          ..joined = JoinedRoom.fromJson(_snapshot())
          ..fresh = true
          ..soloRoomIdleWarningTargetUserId = 'host';
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: SoloRoomKeepalive(
            voice: voice,
            room: voice.joined!,
            myId: 'host',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('هذه الغرفة هادئة وقد تُغلق قريبًا.'), findsOneWidget);
    expect(find.text('أبقِ الغرفة مفتوحة'), findsOneWidget);
    await tester.tap(find.text('أبقِ الغرفة مفتوحة'));
    await tester.pumpAndSettle();
    expect(voice.error, isA<ApiFailure>());
    expect(voice.soloRoomIdleWarningTargetUserId, 'host');
    expect(find.text('أبقِ الغرفة مفتوحة'), findsOneWidget);
    expect(tester.takeException(), isNull);

    failKeepalive = false;
    await tester.tap(find.text('أبقِ الغرفة مفتوحة'));
    await tester.pumpAndSettle();
    expect(keepaliveCalls, 2);
    expect(voice.soloRoomIdleWarningTargetUserId, isNull);
    expect(find.text('ستبقى الغرفة مفتوحة.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warning is hidden from non-hosts and non-solo rooms', (
    tester,
  ) async {
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => http.Response('', 204)),
          accessToken: () async => 'token',
        ),
      ),
    )..soloRoomIdleWarningTargetUserId = 'host';
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SoloRoomKeepalive(
            voice: voice,
            room: JoinedRoom.fromJson(_snapshot(role: 'SPEAKER')),
            myId: 'host',
          ),
        ),
      ),
    );
    expect(find.byType(Card), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SoloRoomKeepalive(
            voice: voice,
            room: JoinedRoom.fromJson(_snapshot(participantCount: 2)),
            myId: 'host',
          ),
        ),
      ),
    );
    expect(find.byType(Card), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
