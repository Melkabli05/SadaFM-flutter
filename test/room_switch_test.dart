import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/live_room_screen.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _targetRoom = {
  'id': 'target-room',
  'title': 'French practice',
  'topic': 'Travel stories',
  'hostId': 'host',
  'targetLanguage': 'fr',
  'participantCount': 2,
  'host': {'userId': 'host', 'displayName': 'Host'},
};

class _SwitchVoice extends LiveVoice {
  _SwitchVoice(super.api);

  final connectionAttempts = <String>[];

  @override
  Future<void> connect(String id) async {
    connectionAttempts.add(id);
    roomId = id;
    notifyListeners();
  }
}

class _RoomSwitchProfile extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('me', 'Me', 'me', 'ar', ['fr'], '', null);
}

void main() {
  testWidgets('opening a room route starts the card join flow', (tester) async {
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path.endsWith('/target-room')) {
          return http.Response(jsonEncode(_targetRoom), 200);
        }
        return http.Response('', 404);
      }),
      accessToken: () async => 'token',
    );
    addTearDown(api.client.close);
    final voice = _SwitchVoice(RoomApi(api));
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          roomClientProvider.overrideWithValue(api),
          liveVoiceProvider.overrideWithValue(voice),
          memberProfileProvider.overrideWith(_RoomSwitchProfile.new),
          configurationProvider.overrideWithValue(
            const MobileConfiguration(
              '',
              '',
              '',
              'https://users.test',
              'https://rooms.test',
            ),
          ),
        ],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LiveRoomScreen('target-room'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(voice.connectionAttempts, ['target-room']);
    expect(voice.roomId, 'target-room');
    expect(tester.takeException(), isNull);
  });

  testWidgets('an ended room route does not start a join attempt', (
    tester,
  ) async {
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path.endsWith('/target-room')) {
          return http.Response(
            '{"type":"urn:SadaFM:live-communication:problem:voice-room-not-found"}',
            404,
          );
        }
        return http.Response('', 404);
      }),
      accessToken: () async => 'token',
    );
    addTearDown(api.client.close);
    final voice = _SwitchVoice(RoomApi(api));
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          roomClientProvider.overrideWithValue(api),
          liveVoiceProvider.overrideWithValue(voice),
          memberProfileProvider.overrideWith(_RoomSwitchProfile.new),
          configurationProvider.overrideWithValue(
            const MobileConfiguration(
              '',
              '',
              '',
              'https://users.test',
              'https://rooms.test',
            ),
          ),
        ],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LiveRoomScreen('target-room'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Room ended'), findsOneWidget);
    expect(voice.connectionAttempts, isEmpty);
    expect(voice.roomId, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching confirms leave then joins the selected room', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET' &&
            request.url.path.endsWith('/target-room')) {
          return http.Response(jsonEncode(_targetRoom), 200);
        }
        if (request.method == 'POST' && request.url.path.endsWith('/leave')) {
          return http.Response('', 204);
        }
        return http.Response('', 404);
      }),
      accessToken: () async => 'token',
    );
    addTearDown(api.client.close);
    final voice = _SwitchVoice(RoomApi(api))..roomId = 'current-room';
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          roomClientProvider.overrideWithValue(api),
          liveVoiceProvider.overrideWithValue(voice),
          memberProfileProvider.overrideWith(_RoomSwitchProfile.new),
          configurationProvider.overrideWithValue(
            const MobileConfiguration(
              '',
              '',
              '',
              'https://users.test',
              'https://rooms.test',
            ),
          ),
        ],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LiveRoomScreen('target-room'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('French practice'), findsOneWidget);
    final attendance = find.byKey(const ValueKey('room-header-attendance'));
    expect(find.text('French'), findsOneWidget);
    expect(attendance, findsOneWidget);
    expect(
      tester.widget<Semantics>(attendance).properties.label,
      '2 participants',
    );
    expect(
      find.descendant(of: attendance, matching: find.text('2')),
      findsOneWidget,
    );
    expect(find.text('Travel stories'), findsOneWidget);
    await tester.tap(find.text('Leave and join'));
    await tester.pumpAndSettle();

    expect(find.text('Switch rooms?'), findsOneWidget);
    expect(
      requests.where((request) => request.url.path.endsWith('/leave')),
      isEmpty,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(voice.roomId, 'current-room');
    expect(voice.connectionAttempts, isEmpty);

    await tester.tap(find.text('Leave and join'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave and join').last);
    await tester.pumpAndSettle();

    expect(
      requests
          .where((request) => request.url.path.endsWith('/leave'))
          .map((request) => '${request.method} ${request.url.path}'),
      ['POST /api/v1/voice-rooms/current-room/participants/leave'],
    );
    expect(voice.connectionAttempts, ['target-room']);
    expect(voice.roomId, 'target-room');
    expect(tester.takeException(), isNull);
  });
}
