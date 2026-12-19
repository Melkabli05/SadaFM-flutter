import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_quiz_pack.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _room() => {
  'id': 'room-1',
  'title': 'Word practice',
  'topic': '',
  'hostId': 'host',
  'targetLanguage': 'en',
  'nativeLanguage': 'ar',
  'maxStageSeats': 5,
  'status': 'ACTIVE',
  'createdAt': '2026-12-12T10:00:00Z',
  'speakers': ['host'],
  'participantCount': 2,
  'handRaiseCount': 0,
  'host': {'userId': 'host', 'displayName': 'Host'},
};

Map<String, dynamic> _activity({
  String id = 'activity-1',
  int current = 1,
  int remaining = 2,
  bool revealed = true,
  bool withChain = true,
  String categoryLabel = 'Word chain',
}) => {
  'id': id,
  'type': 'WORD_CHALLENGE',
  'authorId': 'host',
  'prompt': 'An animal that neighs',
  'wordMask': 'h***e',
  if (revealed) 'answerText': 'horse',
  'revealed': revealed,
  if (withChain)
    'wordChain': {
      'categoryLabel': categoryLabel,
      'currentNumber': current,
      'totalCount': 3,
      'remainingCount': remaining,
    },
};

Map<String, dynamic> _snapshot({
  String role = 'HOST',
  Map<String, dynamic>? activity,
}) => {
  'role': role,
  'isModerator': false,
  'room': _room(),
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
    'engagement': <String, dynamic>{'activity': activity, 'poll': null},
  },
};

ApiClient _api(http.Client transport) => ApiClient(
  origin: Uri.https('rooms.test'),
  client: transport,
  accessToken: () async => 'token',
);

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);

  @override
  bool get connected => true;
}

Widget _app(Widget child, {Locale locale = const Locale('en')}) =>
    ProviderScope(
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SafeArea(child: child)),
      ),
    );

void main() {
  test(
    'ready-made quiz packs match the practice language without fallback',
    () {
      expect(ReadyQuizPack.forLanguage('es'), isEmpty);
      for (final tag in ['en', 'fr-CA', 'ar_MA']) {
        final packs = ReadyQuizPack.forLanguage(tag);
        expect(packs, hasLength(5));
        for (final pack in packs) {
          expect(pack.questionIds.toSet(), hasLength(5));
          expect(pack.startFields.keys, ['type', 'quizPackSelection']);
        }
      }
    },
  );

  testWidgets('ready-made quiz posts only the selected pack and question IDs', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      if (request.method == 'POST') return http.Response('{}', 200);
      return http.Response(jsonEncode(_snapshot()), 200);
    });
    addTearDown(transport.close);
    final voice = _ConnectedVoice(RoomApi(_api(transport)))
      ..roomId = 'room-1'
      ..fresh = true;
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => FilledButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => ActivityEditor(voice, [
                RoomActivity.quiz,
              ], roomLanguage: 'en'),
            ),
            child: const Text('Open editor'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    expect(find.text('5 questions'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Write a question'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(3));
    await tester.enterText(find.byType(TextFormField).first, 'Keep this draft');
    await tester.tap(find.text('Ready-made'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write a question'));
    await tester.pumpAndSettle();
    expect(find.text('Keep this draft'), findsOneWidget);
    await tester.tap(find.text('Ready-made'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Capital cities'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Landmark trail').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start an activity'));
    await tester.pumpAndSettle();
    final start = requests.singleWhere((request) => request.method == 'POST');
    expect(start.url.path, '/api/v1/voice-rooms/room-1/activity');
    expect(jsonDecode(start.body), {
      'type': 'QUIZ_ROUND',
      'quizPackSelection': {
        'packId': 'landmarks',
        'questionIds': [for (var i = 1; i <= 5; i++) 'landmarks-$i'],
      },
    });
  });

  testWidgets('Arabic quiz setup fits with large text and dark high contrast', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final transport = MockClient((_) async => http.Response('', 404));
    addTearDown(transport.close);
    final voice = _ConnectedVoice(RoomApi(_api(transport)));
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          darkTheme: SadaTheme.dark,
          highContrastDarkTheme: SadaTheme.highContrastDark,
          themeMode: ThemeMode.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.8),
              highContrast: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: ActivityEditor(voice, [
              RoomActivity.quiz,
            ], roomLanguage: 'ar'),
          ),
        ),
      ),
    );
    expect(find.text('عواصم العالم'), findsOneWidget);
    expect(find.textContaining('عدد الأسئلة:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'quiz results distinguish the confirmed answer and my wrong choice',
    (tester) async {
      final transport = MockClient((_) async => http.Response('', 404));
      addTearDown(transport.close);
      final snapshot = _snapshot(
        role: 'SPEAKER',
        activity: {
          'id': 'quiz',
          'type': 'QUIZ_ROUND',
          'authorId': 'host',
          'prompt': 'Choose the word',
          'options': ['Horse', 'Cat', 'Dog'],
          'quizChain': {'currentNumber': 2, 'totalCount': 5},
        },
      );
      final engagement =
          snapshot['snapshot']['engagement'] as Map<String, dynamic>;
      engagement['myGuess'] = 1;
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..fresh = true
        ..joined = JoinedRoom.fromJson(snapshot);
      addTearDown(voice.dispose);
      Widget app() => _app(LiveActivityPanel(voice, voice.joined!, 'speaker'));
      await tester.pumpWidget(app());
      expect(find.byType(ChoiceChip), findsNWidgets(3));
      expect(find.text('Question 2 of 5'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);

      engagement['activity'] = {
        ...engagement['activity'] as Map<String, dynamic>,
        'answerIndex': 0,
      };
      voice.joined = JoinedRoom.fromJson(snapshot);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(find.byType(ChoiceChip), findsNothing);
      Chip chip(String label) => tester.widget<Chip>(
        find.ancestor(of: find.text(label), matching: find.byType(Chip)),
      );
      final context = tester.element(find.byType(LiveActivityPanel));
      final colors = Theme.of(context).colorScheme;
      expect(
        chip('Horse').backgroundColor,
        SadaAccent.positive.colors(colors).container,
      );
      expect(chip('Cat').backgroundColor, colors.errorContainer);
      expect(chip('Dog').backgroundColor, colors.surfaceContainer);
      expect(
        tester.widget<Text>(find.text('Horse')).semanticsLabel,
        'Horse, Correct answer',
      );
      expect(
        tester.widget<Text>(find.text('Cat')).semanticsLabel,
        'Cat, Incorrect answer',
      );
      final finished = _snapshot(role: 'SPEAKER');
      finished['snapshot']['engagement']['gamification'] = {
        'players': [
          {'userId': 'host', 'quizRank': 1, 'quizPoints': 12},
        ],
      };
      voice.joined = JoinedRoom.fromJson(finished);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Activity ended'), findsOneWidget);
      await tester.tap(find.text('Room standings'));
      await tester.pumpAndSettle();
      expect(find.text('12 pts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the editor can start a bounded multi-clue word chain', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      if (request.method == 'POST' &&
          request.url.path == '/api/v1/voice-rooms/room-1/activity') {
        return http.Response('{}', 200);
      }
      if (request.method == 'GET' &&
          request.url.path.endsWith('/participants/snapshot')) {
        return http.Response(
          jsonEncode(_snapshot(activity: _activity(revealed: false))),
          200,
        );
      }
      return http.Response('', 404);
    });
    addTearDown(transport.close);
    final voice = _ConnectedVoice(RoomApi(_api(transport)))
      ..roomId = 'room-1'
      ..fresh = true;
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => FilledButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (_) => ActivityEditor(voice, [RoomActivity.word]),
            ),
            child: const Text('Open editor'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with more clues'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add another clue'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(6));
    await tester.enterText(fields.at(0), 'An animal that neighs');
    await tester.enterText(fields.at(1), 'horse');
    await tester.enterText(fields.at(2), 'A large grey animal');
    await tester.enterText(fields.at(3), 'elephant');
    await tester.enterText(fields.at(4), 'The fastest land animal');
    await tester.enterText(fields.at(5), 'cheetah');
    final submit = find.text('Start an activity');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    final start = requests.firstWhere((request) => request.method == 'POST');
    expect(start.headers['authorization'], 'Bearer token');
    expect(jsonDecode(start.body), {
      'type': 'WORD_CHALLENGE',
      'prompt': 'An animal that neighs',
      'answerText': 'horse',
      'wordChain': {
        'categoryLabel': 'Word chain',
        'items': [
          {'prompt': 'A large grey animal', 'answerText': 'elephant'},
          {'prompt': 'The fastest land animal', 'answerText': 'cheetah'},
        ],
      },
    });
    expect(
      requests.last.url.path,
      '/api/v1/voice-rooms/room-1/participants/snapshot',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'host can retry advancing the chain and stop its remaining clues',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 720);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final requests = <http.Request>[];
      var advances = 0;
      var activity = _activity(categoryLabel: 'سلسلة كلمات');
      final transport = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/activity/word-chain/next')) {
          advances++;
          if (advances == 1) return http.Response('', 503);
          activity = _activity(
            id: 'activity-2',
            current: 2,
            remaining: 1,
            categoryLabel: 'سلسلة كلمات',
          );
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/activity/word-chain/stop')) {
          activity = _activity(
            id: 'activity-2',
            current: 2,
            remaining: 0,
            withChain: false,
            categoryLabel: 'سلسلة كلمات',
          );
          return http.Response('{}', 200);
        }
        if (request.method == 'GET' &&
            request.url.path.endsWith('/participants/snapshot')) {
          return http.Response(
            jsonEncode(_snapshot(activity: activity)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('', 404);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..fresh = true
        ..joined = JoinedRoom.fromJson(_snapshot(activity: activity));
      addTearDown(voice.dispose);

      await tester.pumpWidget(
        _app(
          ListenableBuilder(
            listenable: voice,
            builder: (_, _) => SingleChildScrollView(
              child: LiveActivityPanel(voice, voice.joined!, 'host'),
            ),
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('سلسلة كلمات · اللغز 1 من 3 · المتبقي 2'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('room-expanded-activity')),
        findsOneWidget,
      );
      var advance = find.text('اللغز التالي');
      await tester.ensureVisible(advance);
      await tester.tap(advance);
      await tester.pumpAndSettle();
      expect(voice.error, isA<ApiFailure>());
      expect(find.text('اللغز التالي'), findsOneWidget);
      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        [
          'POST /api/v1/voice-rooms/room-1/activity/word-chain/next',
          'GET /api/v1/voice-rooms/room-1/participants/snapshot',
        ],
      );
      expect(voice.fresh, isTrue);
      expect(voice.busy, isFalse);

      advance = find.text('اللغز التالي');
      await tester.ensureVisible(advance);
      await tester.tap(advance);
      await tester.pumpAndSettle();
      expect(advances, 2);
      expect(
        requests
            .where(
              (request) =>
                  request.url.path.endsWith('/activity/word-chain/next'),
            )
            .map((request) => jsonDecode(request.body))
            .toList(),
        [
          {'id': 'activity-1'},
          {'id': 'activity-1'},
        ],
      );
      expect(
        find.text('سلسلة كلمات · اللغز 2 من 3 · المتبقي 1'),
        findsOneWidget,
      );

      final stop = find.text('أوقف سلسلة الألغاز');
      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      expect(
        find.text('ستُزال الألغاز المتبقية من هذا النشاط.'),
        findsOneWidget,
      );
      expect(
        requests.where(
          (request) => request.url.path.endsWith('/activity/word-chain/stop'),
        ),
        isEmpty,
      );
      await tester.tap(
        find.descendant(
          of: find.bySubtype<AlertDialog>(),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      final stopRequest = requests.firstWhere(
        (request) => request.url.path.endsWith('/activity/word-chain/stop'),
      );
      expect(jsonDecode(stopRequest.body), {'id': 'activity-2'});
      expect(find.text('أوقف سلسلة الألغاز'), findsNothing);
      expect(find.text('سلسلة كلمات · اللغز 2 من 3 · المتبقي 0'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('speakers do not see host-only chain controls', (tester) async {
    final transport = MockClient((_) async => http.Response('', 404));
    addTearDown(transport.close);
    final voice = _ConnectedVoice(RoomApi(_api(transport)))
      ..roomId = 'room-1'
      ..fresh = true
      ..joined = JoinedRoom.fromJson(
        _snapshot(role: 'SPEAKER', activity: _activity()),
      );
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      _app(LiveActivityPanel(voice, voice.joined!, 'speaker')),
    );
    expect(find.text('Next clue'), findsNothing);
    expect(find.text('Stop chain'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
