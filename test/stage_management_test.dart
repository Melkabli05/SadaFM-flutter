import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_actions.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);
  @override
  bool get connected => true;
}

Map<String, dynamic> snapshot({
  String role = 'HOST',
  List<String> mods = const ['mod'],
  List<String> muted = const [],
}) => {
  'role': role,
  'isModerator': role == 'SPEAKER',
  'room': {
    'id': 'room',
    'title': 'Practice',
    'hostId': 'host',
    'targetLanguage': 'ar',
    'participantCount': 4,
    'maxStageSeats': 4,
  },
  'snapshot': {
    'speakers': [
      for (final id in ['host', 'mod', 'sam'])
        {'userId': id, 'displayName': id},
    ],
    'moderators': mods,
    'hostMuted': muted,
    'handRaiseProfiles': [],
    'handRaiseQueue': [],
    'audience': {
      'audiencePreview': [
        {'userId': 'guest', 'displayName': 'guest'},
      ],
    },
  },
};

void main() {
  test('moderator actions respect host, peer and self roles', () {
    final room = JoinedRoom.fromJson(snapshot(role: 'SPEAKER'));
    for (final protected in ['host', 'mod']) {
      expect(room.canModerate('mod', protected), isFalse);
    }
    expect(room.canModerate('mod', 'sam'), isTrue);
    final listener = JoinedRoom.fromJson(snapshot(role: 'LISTENER'));
    expect(listener.canModerate('guest', 'sam'), isFalse);
  });

  test(
    'raised-hand responses revalidate queue, capacity, role and room',
    () async {
      final writes = <String>[];
      var role = 'HOST';
      var capacity = 3;
      var queue = <String>['guest'];
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              if (request.url.path.endsWith('/snapshot')) {
                final data = snapshot(role: role);
                data['room']['maxStageSeats'] = capacity;
                data['snapshot']['handRaiseQueue'] = queue;
                return http.Response(jsonEncode(data), 200);
              }
              writes.add(request.url.path);
              queue = [];
              return http.Response('', 204);
            }),
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room';
      addTearDown(voice.dispose);
      await voice.refresh();
      expect(
        await voice.respondToRaisedHand('room', 'guest', approve: true),
        isFalse,
      );
      expect(writes, isEmpty);
      expect(
        voice.canRespondToRaisedHand('room', 'guest', approve: false),
        isTrue,
      );
      capacity = 4;
      role = 'LISTENER';
      await voice.refresh();
      expect(
        await voice.respondToRaisedHand('room', 'guest', approve: false),
        isFalse,
      );
      role = 'HOST';
      await voice.refresh();
      expect(
        await voice.respondToRaisedHand('old-room', 'guest', approve: true),
        isFalse,
      );
      expect(
        await voice.respondToRaisedHand('room', 'unknown', approve: true),
        isFalse,
      );
      expect(writes, isEmpty);
      expect(
        await voice.respondToRaisedHand('room', 'guest', approve: true),
        isTrue,
      );
      expect(writes, ['/api/v1/voice-rooms/room/stage/promote/guest']);
      expect(
        voice.canRespondToRaisedHand('room', 'guest', approve: false),
        isFalse,
      );
    },
  );

  testWidgets(
    'a pending moderator confirmation cannot survive lost permission',
    (tester) async {
      var role = 'HOST';
      final mutations = <String>[];
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              if (request.url.path.endsWith('/snapshot')) {
                return http.Response(jsonEncode(snapshot(role: role)), 200);
              }
              mutations.add(request.url.path);
              return http.Response('', 204);
            }),
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room';
      addTearDown(voice.dispose);
      await voice.refresh();
      final original = voice.joined!;
      final sam = original.speakers.firstWhere((member) => member.id == 'sam');
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: voice,
              builder: (context, _) => RoomMemberActions(
                voice: voice,
                room: original,
                currentUserId: 'host',
                member: sam,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Manage sam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make moderator'));
      await tester.pumpAndSettle();
      role = 'LISTENER';
      await voice.refresh();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Make moderator'));
      await tester.pumpAndSettle();
      expect(mutations, isEmpty);
      expect(find.byTooltip('Manage sam'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'stage controls confirm elevated privileges and reflect the server snapshot',
    (tester) async {
      final mutations = <String>[];
      final mods = ['mod'], muted = <String>[];
      final client = MockClient((r) async {
        final path = r.url.path;
        if (r.method == 'GET' && path.endsWith('/participants/snapshot')) {
          return http.Response(
            jsonEncode(snapshot(mods: mods, muted: muted)),
            200,
          );
        }
        mutations.add('${r.method} $path');
        switch ((r.method, path)) {
          case ('POST', '/api/v1/voice-rooms/room/stage/moderator/sam'):
            mods.add('sam');
          case ('POST', '/api/v1/voice-rooms/room/stage/mute/sam'):
            muted.add('sam');
          case ('DELETE', '/api/v1/voice-rooms/room/stage/mute/sam'):
            muted.remove('sam');
          default:
            return http.Response('', 403);
        }
        return http.Response('', 204);
      });
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: client,
            accessToken: () async => 'token',
          ),
        ),
      )..roomId = 'room';
      addTearDown(voice.dispose);
      await voice.refresh();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: voice,
              builder: (c, _) => StageSpeakers(
                voice: voice,
                room: voice.joined!,
                currentUserId: 'host',
              ),
            ),
          ),
        ),
      );
      Future<void> tapMenu(String action) async {
        if (find.byTooltip('Manage sam').evaluate().isEmpty) {
          await tester.tap(
            find.byKey(const ValueKey('room-speaker-profile-sam')),
          );
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byTooltip('Manage sam'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
      }

      expect(find.byTooltip('Manage host'), findsNothing);
      await tapMenu('Make moderator');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(mutations, isEmpty);
      await tapMenu('Make moderator');
      await tester.tap(find.widgetWithText(FilledButton, 'Make moderator'));
      await tester.pumpAndSettle();
      expect(voice.joined!.moderators, contains('sam'));
      await tapMenu('Mute');
      expect(voice.joined!.hostMuted('sam'), isTrue);
      await tapMenu('Allow microphone use');
      expect(voice.joined!.hostMuted('sam'), isFalse);
      expect(mutations, [
        'POST /api/v1/voice-rooms/room/stage/moderator/sam',
        'POST /api/v1/voice-rooms/room/stage/mute/sam',
        'DELETE /api/v1/voice-rooms/room/stage/mute/sam',
      ]);
    },
  );
}
