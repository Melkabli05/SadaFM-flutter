import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/live_room_screen.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _ProfileController extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('host', 'Host', 'host', 'en', [], '', null);
}

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);

  @override
  bool get connected => true;
}

Map<String, dynamic> _roomJson() => {
  'id': 'room',
  'title': 'Practice',
  'topic': '',
  'hostId': 'host',
  'targetLanguage': 'fr',
  'maxStageSeats': 4,
  'participantCount': 1,
  'host': {'userId': 'host', 'displayName': 'Host'},
};

Map<String, dynamic> _joinedRoomJson() => {
  'role': 'HOST',
  'isModerator': false,
  'room': _roomJson(),
  'snapshot': {
    'speakers': [
      {'userId': 'host', 'displayName': 'Host', 'avatarUrl': null},
    ],
    'audienceCount': 0,
    'audience': {
      'audiencePreview': [],
      'hasMoreAudience': false,
      'nextCursor': null,
    },
    'moderators': [],
    'hostMuted': [],
    'handRaiseProfiles': [],
    'handRaiseQueue': [],
    'pendingInvites': [],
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

void main() {
  testWidgets(
    'minimizing returns to the previous route and keeps LiveKit state',
    (tester) async {
      final requests = <http.Request>[];
      final api = ApiClient(
        origin: Uri.https('rooms.test'),
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'GET' && request.url.path.endsWith('/room')) {
            return http.Response(
              jsonEncode(_roomJson()),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('', 204);
        }),
        accessToken: () async => 'token',
      );
      addTearDown(api.client.close);
      final voice = _ConnectedVoice(RoomApi(api))
        ..roomId = 'room'
        ..fresh = true
        ..joined = JoinedRoom.fromJson(_joinedRoomJson());
      addTearDown(voice.dispose);

      late GoRouter router;
      router = GoRouter(
        initialLocation: '/rooms',
        routes: [
          GoRoute(
            path: '/rooms',
            builder: (context, state) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => router.push('/room/room'),
                  child: const Text('Open room'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/room/:id',
            builder: (context, state) =>
                LiveRoomScreen(state.pathParameters['id']!),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roomClientProvider.overrideWithValue(api),
            liveVoiceProvider.overrideWithValue(voice),
            memberProfileProvider.overrideWith(_ProfileController.new),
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
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.tap(find.text('Open room'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveRoomScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Minimize'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/rooms');
      expect(voice.roomId, 'room');
      expect(voice.connected, isTrue);
      expect(requests.map((request) => request.method), ['GET']);
    },
  );
}
