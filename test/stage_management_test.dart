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
