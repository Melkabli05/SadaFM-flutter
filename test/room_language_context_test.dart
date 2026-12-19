import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _member(String id, String name, String language) => {
  'userId': id,
  'displayName': name,
  'avatarUrl': null,
  'nativeLanguage': language,
  'isReconnecting': false,
};

JoinedRoom _room() => JoinedRoom.fromJson({
  'role': 'HOST',
  'isModerator': false,
  'room': {
    'id': 'room',
    'title': 'Practice',
    'topic': '',
    'hostId': 'host',
    'targetLanguage': 'ar',
    'maxStageSeats': 4,
    'participantCount': 3,
  },
  'snapshot': {
    'speakers': [_member('host', 'Host', 'fr')],
    'audienceCount': 1,
    'audience': {
      'audiencePreview': [_member('listener', 'Listener', 'en')],
      'hasMoreAudience': false,
      'nextCursor': null,
    },
    'moderators': [],
    'hostMuted': [],
    'handRaiseProfiles': [_member('raised', 'Raised', 'ar')],
    'handRaiseQueue': ['raised'],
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
});

LiveVoice _voice() =>
    LiveVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient(
              (_) async => throw StateError('unexpected API call'),
            ),
            accessToken: () async => 'token',
          ),
        ),
      )
      ..roomId = "room"
      ..joined = _room();

void main() {
  testWidgets('room people show language context in quick profiles', (
    tester,
  ) async {
    final voice = _voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                StageSpeakers(
                  voice: voice,
                  room: voice.joined!,
                  currentUserId: 'host',
                ),
                StagePeople(
                  voice: voice,
                  room: voice.joined!,
                  currentUserId: 'host',
                ),
                Builder(
                  builder: (context) => TextButton(
                    key: const ValueKey('raised-hands-test-trigger'),
                    onPressed: () => showRoomSessionSheet<void>(
                      context: context,
                      voice: voice,
                      isScrollControlled: true,
                      builder: (_) => SingleChildScrollView(
                        child: RoomRaisedHands(
                          voice: voice,
                          room: voice.joined!,
                          members: voice.joined!.queue,
                          canManageRoom: true,
                          imageOrigin: null,
                        ),
                      ),
                    ),
                    child: const Text('Raised hands'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Native language: French'), findsNothing);
    expect(find.text('Native language: Arabic'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('raised-hands-test-trigger')));
    await tester.pumpAndSettle();
    expect(find.text('Native language: Arabic'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-speaker-profile-host')));
    await tester.pumpAndSettle();
    expect(find.text('Native language: French'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('room-audience-profile-listener')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Native language: English'), findsOneWidget);
  });

  testWidgets('room people fit a compact Arabic RTL layout', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final voice = _voice();
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                StageSpeakers(
                  voice: voice,
                  room: voice.joined!,
                  currentUserId: 'host',
                ),
                StagePeople(
                  voice: voice,
                  room: voice.joined!,
                  currentUserId: 'host',
                ),
                Builder(
                  builder: (context) => TextButton(
                    key: const ValueKey('raised-hands-test-trigger'),
                    onPressed: () => showRoomSessionSheet<void>(
                      context: context,
                      voice: voice,
                      isScrollControlled: true,
                      builder: (_) => SingleChildScrollView(
                        child: RoomRaisedHands(
                          voice: voice,
                          room: voice.joined!,
                          members: voice.joined!.queue,
                          canManageRoom: true,
                          imageOrigin: null,
                        ),
                      ),
                    ),
                    child: const Text('Raised hands'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('اللغة الأم: الفرنسية'), findsNothing);
    expect(find.text('اللغة الأم: العربية'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('raised-hands-test-trigger')));
    await tester.pumpAndSettle();
    expect(find.text('اللغة الأم: العربية'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('room-audience-profile-listener')),
    );
    await tester.pumpAndSettle();
    expect(find.text('اللغة الأم: الإنجليزية'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
