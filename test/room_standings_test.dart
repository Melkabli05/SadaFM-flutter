import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_standings_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

JoinedRoom _room({
  int points = 25,
  bool empty = false,
  String role = 'LISTENER',
  bool isModerator = false,
  bool active = false,
}) => JoinedRoom.fromJson({
  'role': role,
  'isModerator': isModerator,
  'room': {
    'id': 'room-1',
    'title': 'Practice',
    'topic': 'Travel',
    'hostId': 'host',
    'targetLanguage': 'ar',
    'nativeLanguage': 'en',
    'maxStageSeats': 6,
    'status': 'ACTIVE',
    'createdAt': '2026-12-11T00:00:00Z',
    'speakers': ['host'],
    'participantCount': 3,
    'handRaiseCount': 0,
    'host': {'userId': 'host', 'displayName': 'Host'},
  },
  'snapshot': {
    'speakers': [
      {'userId': 'host', 'displayName': 'Host'},
    ],
    'audience': {
      'audiencePreview': [
        {'userId': 'peer', 'displayName': 'Peer'},
      ],
    },
    'engagement': {
      if (active) 'activity': {'id': 'game-2', 'type': 'QUIZ_ROUND'},
      if (!empty)
        'gamification': {
          'leaderboard': [
            {'userId': 'host', 'rank': 1, 'points': 40},
            {'userId': 'me', 'rank': 2, 'points': points},
            {'userId': 'peer', 'rank': 2, 'points': points},
          ],
          'players': [
            {'userId': 'host', 'quizRank': 3, 'quizPoints': 10},
            {'userId': 'me', 'quizRank': 1, 'quizPoints': 20},
            {'userId': 'peer', 'quizRank': 1, 'quizPoints': 20},
          ],
        },
    },
  },
});

class _StandingsVoice extends LiveVoice {
  _StandingsVoice()
    : super(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((_) async {
              fail('Standings must not create a network request');
            }),
            accessToken: () async => 'token',
          ),
        ),
      ) {
    roomId = 'room-1';
    joined = _room();
    fresh = true;
  }

  bool online = true;
  @override
  bool get connected => online;

  void replace(JoinedRoom room, {bool isFresh = true}) {
    joined = room;
    fresh = isFresh;
    notifyListeners();
  }

  void switchRoom() {
    roomId = 'new-room';
    joined = null;
    notifyListeners();
  }
}

Widget _app(
  LiveVoice voice, {
  Locale locale = const Locale('en'),
  bool dark = false,
  double scale = 1,
  bool quizResults = false,
}) => MaterialApp(
  locale: locale,
  theme: dark ? SadaTheme.dark : SadaTheme.light,
  highContrastDarkTheme: SadaTheme.highContrastDark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(scale), highContrast: dark),
    child: child!,
  ),
  home: Scaffold(
    body: Builder(
      builder: (context) => FilledButton(
        onPressed: () =>
            showRoomStandings(context, voice, 'me', quizResults: quizResults),
        child: const Text('Open'),
      ),
    ),
  ),
);

void main() {
  test(
    'server ranks, ties and points are preserved without deriving scores',
    () {
      final standings = _room().standings;
      expect(standings.forMode(RoomStandingMode.overall).map((e) => e.userId), [
        'host',
        'me',
        'peer',
      ]);
      expect(standings.forMode(RoomStandingMode.overall).map((e) => e.rank), [
        1,
        2,
        2,
      ]);
      expect(standings.forMode(RoomStandingMode.quiz).map((e) => e.rank), [
        1,
        1,
        3,
      ]);
      expect(standings.forMode(RoomStandingMode.quiz).map((e) => e.points), [
        20,
        20,
        10,
      ]);
      expect(standings.forMode(RoomStandingMode.story), isEmpty);
      expect(_room(empty: true).standings.isEmpty, isTrue);
    },
  );

  test('missing and malformed snapshot rows fail closed', () {
    final data = RoomStandings.fromSnapshot({
      'leaderboard': [
        {'userId': 'a', 'rank': 2, 'points': 12},
        {'userId': 'a', 'rank': 1, 'points': 80},
        {'userId': 'b', 'rank': 0, 'points': 9},
        {'userId': 'c', 'rank': 1, 'points': '20'},
        {'userId': 'd', 'rank': 1, 'points': -1},
        null,
      ],
      'players': {},
    });
    expect(data.forMode(RoomStandingMode.overall).single.rank, 2);
    expect(data.forMode(RoomStandingMode.quiz), isEmpty);
    expect(RoomStandings.fromSnapshot(null).isEmpty, isTrue);
  });

  testWidgets(
    'compact sheet stays live and does not reconnect or issue requests',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final voice = _StandingsVoice();
      addTearDown(voice.dispose);
      await tester.pumpWidget(_app(voice));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Room standings'), findsOneWidget);
      expect(find.text('25 pts'), findsNWidgets(2));
      expect(find.text('You'), findsOneWidget);
      expect(find.text('Peer'), findsOneWidget);
      voice.replace(_room(points: 31), isFresh: false);
      await tester.pumpAndSettle();
      expect(find.text('31 pts'), findsNWidgets(2));
      expect(
        find.text('Showing the last available standings.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Quick quiz'));
      await tester.pumpAndSettle();
      expect(find.text('20 pts'), findsNWidgets(2));
      expect(find.text('Rank 1'), findsNWidgets(2));
      voice.switchRoom();
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('320 dp Arabic dark enlarged text and wider dialog are usable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final voice = _StandingsVoice();
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      _app(voice, locale: const Locale('ar'), dark: true, scale: 1.8),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('ترتيب الغرفة'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(840, 600);
    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    voice.switchRoom();
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finished quiz lets only the host open the game picker', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final voice = _StandingsVoice()..replace(_room(role: 'HOST'));
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      ProviderScope(child: _app(voice, quizResults: true)),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Quiz standings'), findsOneWidget);
    expect(find.text('20 pts'), findsNWidgets(2));
    final next = find.byKey(const ValueKey('room-next-game'));
    expect(next, findsOneWidget);

    voice.replace(_room(role: 'HOST', active: true));
    expect(voice.joined!.activity, isNotNull);
    await tester.pumpAndSettle();
    expect(next, findsNothing);

    voice.replace(_room(role: 'HOST'), isFresh: false);
    await tester.pumpAndSettle();
    expect(next, findsNothing);

    voice.replace(_room(role: 'SPEAKER', isModerator: true));
    await tester.pumpAndSettle();
    expect(next, findsNothing);

    voice.replace(_room());
    await tester.pumpAndSettle();
    expect(next, findsNothing);

    voice.replace(_room(isModerator: true));
    await tester.pumpAndSettle();
    expect(next, findsNothing);

    voice.online = false;
    voice.replace(_room(role: 'HOST'));
    await tester.pumpAndSettle();
    expect(next, findsNothing);
    voice.online = true;
    voice.replace(_room(role: 'HOST'));
    await tester.pumpAndSettle();
    expect(next, findsOneWidget);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('Quiz standings'), findsNothing);
    expect(find.byType(ActivityEditor), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    voice.switchRoom();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('no score snapshot does not open the surface', (tester) async {
    final voice = _StandingsVoice()..replace(_room(empty: true));
    addTearDown(voice.dispose);
    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
