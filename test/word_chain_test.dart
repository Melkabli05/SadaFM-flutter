import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSheetRoute, CupertinoButton;
import 'package:flag/flag.dart';

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_game_pack.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_story_completion.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/engagements/data/quiz_rotation.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/quiz_flag.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_quiz_pack.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/engagements/data/engagement_api.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/design_system/primary_action.dart';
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

class _QuizSession extends AccountSession {
  @override
  Future<String?> build() async => 'quiz-account-a';
  void switchAccount(String account) => state = AsyncData(account);
}

class _SmartActivityPreferences extends AccountPreferenceController {
  @override
  Future<AccountPreferences> build() async => AccountPreferences.fromJson({
    'theme': 'LIGHT',
    'uiLanguage': 'en',
    'engagement': {
      'personalizationEnabled': true,
      'preferredCategories': ['geography'],
    },
  }, null);
}

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);

  int? fakeServerNow;
  @override
  int get serverNowMillis => fakeServerNow ?? super.serverNowMillis;

  @override
  bool get connected => true;

  void signalSnapshot(Map<String, dynamic> snapshot, {bool isFresh = true}) {
    joined = JoinedRoom.fromJson(snapshot);
    fresh = isFresh;
    notifyListeners();
  }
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

class _ReadyGameTestBundle extends CachingAssetBundle {
  _ReadyGameTestBundle(this.source);
  final String source;

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      key == 'assets/activities/ready_game_packs_en.json'
      ? source
      : rootBundle.loadString(key, cache: cache);

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
}

void main() {
  testWidgets('completed story export requires confirmed individual consent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final writes = <Map<String, dynamic>>[];
    var completed = false;
    var consent = <String, String>{'speaker': 'EXCLUDE', 'friend': 'ANONYMOUS'};
    Map<String, dynamic> story() => {
      'id': 'story-1',
      'type': 'FINISH_SENTENCE',
      'authorId': 'host',
      'status': completed ? 'COMPLETED' : 'ACTIVE',
      'prompt': 'Once upon a time',
      'storyLines': [
        {'userId': 'speaker', 'author': 'Speaker', 'text': 'Private line'},
        {
          'userId': 'friend',
          'author': 'Secret friend',
          'text': 'A bird landed.',
        },
      ],
      'storyConsents': consent,
      'storySummary': {'lineCount': 2, 'targetBeats': 4},
    };
    Map<String, dynamic> snapshot() => _snapshot(activity: story());
    final transport = MockClient((request) async {
      if (request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        writes.add(body);
        if (request.url.path.endsWith('/activity/complete')) completed = true;
        if (request.url.path.endsWith('/activity/story-consent')) {
          consent = {...consent, 'host': body['consent'] as String};
        }
        return http.Response('{}', 200);
      }
      return http.Response(jsonEncode(snapshot()), 200);
    });
    addTearDown(transport.close);
    final voice = _ConnectedVoice(RoomApi(_api(transport)))
      ..roomId = 'room-1'
      ..signalSnapshot(snapshot());
    addTearDown(voice.dispose);
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      _app(
        ListenableBuilder(
          listenable: voice,
          builder: (context, _) => SingleChildScrollView(
            child: ActivityStoryCompletion(
              voice: voice,
              story: ActivityStory(voice.joined!.activity!),
              me: 'host',
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Finish story'));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    // Confirm only the dialog's action, not the underlying host button.
    await tester.tap(find.text('Finish story').last);
    await tester.pumpAndSettle();
    expect(writes, [
      {'id': 'story-1'},
    ]);
    expect(find.text('Story finished'), findsOneWidget);
    final named = find.byKey(const ValueKey('story-consent-named'));
    await tester.ensureVisible(named);
    await tester.tap(named);
    await tester.pumpAndSettle();
    expect(writes.last, {'id': 'story-1', 'consent': 'INCLUDE_NAME'});
    final copy = find.text('Copy shared story');
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copied, 'Once upon a time\nA bird landed.');
    final private = find.byKey(const ValueKey('story-consent-private'));
    await tester.ensureVisible(private);
    await tester.tap(private);
    await tester.pumpAndSettle();
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copied, 'A bird landed.');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'quiz summary only displays actual own points and confirmed counts',
    (tester) async {
      final transport = MockClient((_) async => http.Response('{}', 200));
      addTearDown(transport.close);
      final snapshot = _snapshot(
        role: 'LISTENER',
        activity: {
          'id': 'quiz',
          'type': 'QUIZ_ROUND',
          'prompt': 'Pick a word',
          'options': ['One', 'Two'],
          'answerIndex': 0,
          'outcomes': [
            {'userId': 'me', 'correct': true, 'points': 30},
            {'userId': 'other', 'correct': true, 'points': 900},
          ],
          'roundSummary': {'totalVotes': 4, 'correctCount': 3},
        },
      );
      snapshot['snapshot']['engagement']['myGuess'] = 0;
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..signalSnapshot(snapshot);
      addTearDown(voice.dispose);
      await tester.pumpWidget(
        _app(
          SingleChildScrollView(
            child: LiveActivityPanel(voice, voice.joined!, 'me'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ActivityResultSummary), findsOneWidget);
      expect(find.text('You got it!'), findsOneWidget);
      expect(find.text('30 pts'), findsOneWidget);
      expect(find.text('900 pts'), findsNothing);
      expect(find.text('3 of 4 correct'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'host pacing advances a confirmed timed turn once and can be paused',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final requests = <http.Request>[];
      Map<String, dynamic> hotSeat({String role = 'HOST'}) => _snapshot(
        role: role,
        activity: {
          'id': 'hot-seat',
          'type': 'HOT_SEAT',
          'authorId': 'host',
          'speakerUserId': 'host',
          'startedAt': 1000,
          'endsAt': 2000,
          'turn': 3,
          'prompt': 'Tell your story',
        },
      );
      final transport = MockClient((request) async {
        if (request.method == 'POST') {
          requests.add(request);
          return http.Response('{}', 200);
        }
        return http.Response(jsonEncode(hotSeat()), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..fakeServerNow = 1000
        ..signalSnapshot(hotSeat());
      addTearDown(voice.dispose);
      expect(voice.canPaceActivity, isTrue);
      voice.setActivityPacing(true);
      expect(voice.activityPacingEnabled, isTrue);
      voice.setActivityPacing(false);
      voice.fakeServerNow = 2000;
      await tester.pump(const Duration(seconds: 1));
      expect(requests, isEmpty);
      voice.fakeServerNow = 1000;
      voice.setActivityPacing(true);
      voice.fakeServerNow = 2000;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      expect(jsonDecode(requests.single.body), {
        'id': 'hot-seat',
        'expectedTurn': 3,
      });
      await tester.pump(const Duration(seconds: 3));
      expect(requests, hasLength(1));
      voice.signalSnapshot(hotSeat(role: 'SPEAKER'));
      voice.fakeServerNow = 1000;
      voice.setActivityPacing(true);
      expect(voice.canPaceActivity, isFalse);
      await tester.pump(const Duration(seconds: 2));
      expect(requests, hasLength(1));
    },
  );

  test('nominating a speaker sends the expected turn and current stage member only', () async {
    final writes = <Map<String, dynamic>>[];
    final data = _snapshot(
      activity: {
        'id': 'story-1',
        'type': 'FINISH_SENTENCE',
        'turn': 3,
        'speakerUserId': 'host',
        'prompt': 'Once upon a time',
      },
    );
    (data['snapshot']['speakers'] as List).add({
      'userId': 'speaker',
      'displayName': 'Speaker',
    });
    final transport = MockClient((request) async {
      if (request.method == 'POST') {
        writes.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('{}', 200);
      }
      return http.Response(jsonEncode(data), 200);
    });
    addTearDown(transport.close);
    final api = _api(transport);
    final voice = _ConnectedVoice(RoomApi(api))
      ..roomId = 'room-1'
      ..signalSnapshot(data);
    addTearDown(voice.dispose);
    final actions = LiveActivityActions(voice, EngagementApi(api));
    expect(
      await actions.nextTurn(
        'story-1',
        expectedTurn: 2,
        speakerUserId: 'speaker',
      ),
      isFalse,
    );
    expect(
      await actions.nextTurn(
        'story-1',
        expectedTurn: 3,
        speakerUserId: 'not-on-stage',
      ),
      isFalse,
    );
    expect(writes, isEmpty);
    expect(
      await actions.nextTurn(
        'story-1',
        expectedTurn: 3,
        speakerUserId: 'speaker',
      ),
      isTrue,
    );
    expect(writes, [
      {'id': 'story-1', 'expectedTurn': 3, 'speakerUserId': 'speaker'},
    ]);
  });

  testWidgets(
    'smart setup suggests a relevant editable pack without starting automatically',
    (tester) async {
      final requests = <http.Request>[];
      final transport = MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(_snapshot()), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..signalSnapshot(_snapshot());
      addTearDown(voice.dispose);
      await tester.pumpWidget(
        _app(
          ActivityEditor(
            voice,
            [RoomActivity.hotSeat, RoomActivity.word],
            smartDefaults: true,
            roomTopic: 'Grammar & vocabulary',
            roomLanguage: 'en',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final clue = find.byKey(const ValueKey((RoomActivity.word, 0)));
      final answer = find.byKey(const ValueKey((RoomActivity.word, 1)));
      expect(clue, findsOneWidget);
      expect(tester.widget<TextFormField>(clue).controller!.text, isNotEmpty);
      expect(tester.widget<TextFormField>(answer).controller!.text, isNotEmpty);
      expect(requests, isEmpty);
      await tester.enterText(clue, 'My clue');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Hot seat'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Word clue'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(clue).controller!.text, 'My clue');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'studio starts a suggested room question with one explicit action',
    (tester) async {
      final requests = <http.Request>[];
      final transport = MockClient((request) async {
        if (request.method == 'POST') {
          requests.add(request);
          return http.Response('{}', 200);
        }
        return http.Response(jsonEncode(_snapshot()), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..signalSnapshot(_snapshot());
      addTearDown(voice.dispose);
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => ActivityEditor(
                  voice,
                  [RoomActivity.hotSeat, RoomActivity.poll],
                  roomTitle: 'What makes you happy?',
                  roomLanguage: 'en',
                  smartDefaults: true,
                  studio: true,
                ),
              ),
              child: const Text('Open studio'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open studio'));
      await tester.pumpAndSettle();
      expect(find.text('For this room'), findsOneWidget);
      expect(
        find.byKey(const ValueKey((RoomActivity.hotSeat, 0))),
        findsNothing,
      );
      expect(find.text('What makes you happy?'), findsOneWidget);
      expect(requests, isEmpty);
      await tester.tap(find.text('Quick start'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      expect(jsonDecode(requests.single.body), {
        'type': 'HOT_SEAT',
        'prompt': 'What makes you happy?',
      });
      expect(find.byType(ActivityEditor), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'smart quiz remembers confirmed choices in account session only',
    (tester) async {
      final transport = MockClient(
        (request) async => request.method == 'POST'
            ? http.Response('{}', 200)
            : http.Response(jsonEncode(_snapshot()), 200),
      );
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..signalSnapshot(_snapshot());
      addTearDown(voice.dispose);
      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(_QuizSession.new),
          accountPreferencesProvider.overrideWith(
            _SmartActivityPreferences.new,
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  ref.watch(sessionProvider);
                  ref.watch(accountPreferencesProvider);
                  return TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => ActivityEditor(
                        voice,
                        [RoomActivity.quiz],
                        roomLanguage: 'en',
                        smartDefaults: true,
                      ),
                    ),
                    child: const Text('Open quiz'),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> open() async {
        await tester.tap(find.text('Open quiz'));
        await tester.pumpAndSettle();
      }

      await open();
      await tester.tap(find.text('Capital cities'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Everyday science');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Everyday science').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quiz options'));
      await tester.pumpAndSettle();
      final ten = find.widgetWithText(ChoiceChip, '10');
      await tester.ensureVisible(ten);
      await tester.tap(ten);
      final easy = find.widgetWithText(ChoiceChip, 'Easy');
      await tester.ensureVisible(easy);
      await tester.tap(easy);
      await tester.pumpAndSettle();
      final start = find.text('Start an activity');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(find.byType(ActivityEditor), findsNothing);
      await open();
      expect(find.text('Everyday science'), findsOneWidget);
      expect(find.text('10 questions'), findsOneWidget);
      await tester.tap(find.text('Quiz options'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Easy'))
            .selected,
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      (container.read(sessionProvider.notifier) as _QuizSession).switchAccount(
        'other-account',
      );
      await tester.pumpAndSettle();
      await open();
      expect(find.text('Capital cities'), findsOneWidget);
      expect(find.text('5 questions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'hot seat, story chain and two truths show actual role and confirmed feedback',
    (tester) async {
      final requests = <http.Request>[];
      var storySent = false;
      var fail = true;
      Map<String, dynamic> storySnapshot() => _snapshot(
        role: 'SPEAKER',
        activity: {
          'id': 'story-1',
          'turn': 2,
          'type': 'FINISH_SENTENCE',
          'authorId': 'host',
          'speakerUserId': 'speaker',
          'prompt': 'Once upon a time',
          'storyLineSubmitted': storySent,
          'storyLines': [
            {'author': 'Host', 'text': 'There was a traveller'},
            if (storySent) {'author': 'Speaker', 'text': 'She crossed the sea'},
          ],
        },
      );
      final transport = MockClient((request) async {
        if (request.method == 'POST') {
          requests.add(request);
          if (fail) return http.Response('', 503);
          storySent = true;
          return http.Response('{}', 200);
        }
        return http.Response(jsonEncode(storySnapshot()), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..signalSnapshot(
          _snapshot(
            role: 'SPEAKER',
            activity: {
              'id': 'hot-seat',
              'type': 'HOT_SEAT',
              'authorId': 'host',
              'speakerUserId': 'host',
              'prompt': 'Tell us about your city',
            },
          ),
        );
      addTearDown(voice.dispose);
      await tester.pumpWidget(
        _app(
          ListenableBuilder(
            listenable: voice,
            builder: (_, _) => SingleChildScrollView(
              child: LiveActivityPanel(voice, voice.joined!, 'speaker'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Host’s turn'), findsOneWidget);
      expect(find.text('Next turn'), findsNothing);
      voice.signalSnapshot(
        _snapshot(
          role: 'SPEAKER',
          activity: {
            'id': 'hot-seat',
            'type': 'HOT_SEAT',
            'authorId': 'host',
            'speakerUserId': 'speaker',
            'prompt': 'Tell us about your city',
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your turn'), findsOneWidget);
      expect(find.text('Next turn'), findsOneWidget);
      voice.signalSnapshot(storySnapshot());
      await tester.pumpAndSettle();
      expect(find.text('Host · There was a traveller'), findsOneWidget);
      final field = find.byKey(const ValueKey('live-activity-draft'));
      final send = find.widgetWithText(SadaPrimaryAction, 'Send');
      await tester.enterText(field, 'She crossed the sea');
      voice.signalSnapshot(storySnapshot(), isFresh: false);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field).controller!.text,
        'She crossed the sea',
      );
      expect(tester.widget<SadaPrimaryAction>(send).onPressed, isNull);
      voice.signalSnapshot(storySnapshot());
      await tester.pumpAndSettle();
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field).controller!.text,
        'She crossed the sea',
      );
      fail = false;
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(requests, hasLength(2));
      expect(
        requests.last.url.path,
        '/api/v1/voice-rooms/room-1/activity/story-line',
      );
      expect(jsonDecode(requests.last.body), {
        'text': 'She crossed the sea',
        'id': 'story-1',
        'expectedTurn': 2,
      });
      expect(field, findsNothing);
      expect(find.text('Speaker · She crossed the sea'), findsOneWidget);
      final truths = {
        'id': 'truths-1',
        'type': 'TWO_TRUTHS',
        'authorId': 'speaker',
        'statements': [
          'I speak French',
          'I live in Rabat',
          'I live on the moon',
        ],
      };
      voice.signalSnapshot(_snapshot(role: 'SPEAKER', activity: truths));
      await tester.pumpAndSettle();
      final answers = find.byType(ActivityAnswerOption);
      expect(answers, findsNWidgets(3));
      expect(
        tester
            .widgetList<ActivityAnswerOption>(answers)
            .every((option) => option.onPressed == null),
        isTrue,
      );
      voice.signalSnapshot(
        _snapshot(role: 'SPEAKER', activity: {...truths, 'oddIndex': 2}),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<ActivityRevealedAnswer>(
              find.byType(ActivityRevealedAnswer),
            )
            .where((option) => option.correct)
            .single
            .text,
        'I live on the moon',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'iOS activity editor is room scoped with native sheet and keeps draft on reconnect',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final transport = MockClient((_) async => http.Response('{}', 200));
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..signalSnapshot(_snapshot());
      addTearDown(voice.dispose);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.build(
              Brightness.light,
              platform: TargetPlatform.iOS,
            ),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      showRoomActivityPicker(context, voice, voice.joined!),
                  child: const Text('Open editor'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      final editor = find.byType(ActivityEditor);
      expect(ModalRoute.of(tester.element(editor)), isA<CupertinoSheetRoute>());
      await tester.tap(find.widgetWithText(ChoiceChip, 'Hot seat'));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey((RoomActivity.hotSeat, 0)));
      await tester.ensureVisible(field);
      await tester.enterText(field, 'My draft');
      voice.signalSnapshot(_snapshot(), isFresh: false);
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(field).controller!.text, 'My draft');
      expect(
        tester
            .widget<CupertinoButton>(
              find.widgetWithText(CupertinoButton, 'Start an activity'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      voice.roomId = null;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(editor, findsNothing);
    },
  );

  test(
    'stale or already confirmed activity actions do not send a request',
    () async {
      final requests = <http.Request>[];
      final transport = MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 200);
      });
      addTearDown(transport.close);
      final api = _api(transport);
      final snapshot = _snapshot(
        activity: {
          'id': 'current-quiz',
          'type': 'QUIZ_ROUND',
          'prompt': 'Pick a word',
          'options': ['One', 'Two'],
        },
      );
      snapshot['snapshot']['engagement']['myGuess'] = 0;
      final voice = _ConnectedVoice(RoomApi(api))
        ..roomId = 'room-1'
        ..signalSnapshot(snapshot);
      addTearDown(voice.dispose);
      final actions = LiveActivityActions(voice, EngagementApi(api));
      expect(await actions.guess('current-quiz', 0), isFalse);
      expect(await actions.guess('current-quiz', 2), isFalse);
      expect(await actions.guess('old-quiz', 1), isFalse);
      expect(await actions.clearActivity('old-quiz'), isFalse);
      expect(await actions.reveal('old-quiz'), isFalse);
      expect(await actions.nextTurn('old-quiz'), isFalse);
      expect(await actions.hint('old-quiz'), isFalse);
      expect(await actions.advanceWordChain('old-quiz'), isFalse);
      expect(await actions.stopWordChain('old-quiz'), isFalse);
      expect(await actions.closePoll('old-poll'), isFalse);
      expect(requests, isEmpty);
    },
  );

  testWidgets('activity editor retains mode drafts and gates stale starts', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      return http.Response(jsonEncode(_snapshot()), 200);
    });
    addTearDown(transport.close);
    final api = _api(transport);
    final voice = _ConnectedVoice(RoomApi(api))
      ..roomId = 'room-1'
      ..signalSnapshot(_snapshot());
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      _app(
        ActivityEditor(voice, [
          RoomActivity.hotSeat,
          RoomActivity.word,
          RoomActivity.poll,
        ], roomTopic: 'Daily life'),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> select(String label) async {
      final chip = find.widgetWithText(ChoiceChip, label);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    Finder field(RoomActivity mode, int index) =>
        find.byKey(ValueKey((mode, index)));
    String text(RoomActivity mode, int index) =>
        tester.widget<TextFormField>(field(mode, index)).controller!.text;
    Future<void> enter(RoomActivity mode, int index, String value) async {
      await tester.ensureVisible(field(mode, index));
      await tester.enterText(field(mode, index), value);
    }

    await enter(RoomActivity.hotSeat, 0, 'My own opening question');
    await select('Word clue');
    await enter(RoomActivity.word, 0, 'A yellow fruit');
    await enter(RoomActivity.word, 1, 'banana');
    await select('Poll');
    await enter(RoomActivity.poll, 0, 'Where should we go?');
    await select('Hot seat');
    expect(text(RoomActivity.hotSeat, 0), 'My own opening question');
    await select('Word clue');
    expect(text(RoomActivity.word, 0), 'A yellow fruit');
    expect(text(RoomActivity.word, 1), 'banana');

    final start = find.widgetWithText(FilledButton, 'Start an activity');
    expect(tester.widget<FilledButton>(start).onPressed, isNotNull);
    voice.signalSnapshot(_snapshot(), isFresh: false);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(text(RoomActivity.word, 1), 'banana');

    voice.signalSnapshot(_snapshot(activity: _activity()));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    expect(
      find.text('This activity cannot be started right now.'),
      findsOneWidget,
    );
    final actions = LiveActivityActions(voice, EngagementApi(api));
    expect(await actions.start({'type': 'WORD_CHALLENGE'}), isFalse);

    await select('Poll');
    expect(text(RoomActivity.poll, 0), 'Where should we go?');
    expect(tester.widget<FilledButton>(start).onPressed, isNotNull);
    final occupied = _snapshot(activity: _activity());
    occupied['snapshot']['engagement']['poll'] = {'status': 'OPEN'};
    voice.signalSnapshot(occupied);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    expect(await actions.openPoll('Vote?', 'Yes', 'No'), isFalse);
    expect(requests, isEmpty);
    expect(tester.takeException(), isNull);
  });

  test(
    'ready-made quiz packs match the practice language without fallback',
    () {
      expect(ReadyQuizPack.forLanguage('es'), isEmpty);
      for (final tag in ['en', 'fr-CA', 'ar_MA']) {
        final packs = ReadyQuizPack.forLanguage(tag);
        expect(packs, hasLength(6));
        expect(
          packs.where((pack) => pack.id.startsWith('flag-clues')),
          hasLength(1),
        );
        for (final pack in packs) {
          expect(pack.questionIds.toSet(), hasLength(5));
          expect(pack.startFields.keys, ['type', 'quizPackSelection']);
        }
      }
    },
  );

  test(
    'the complete catalog allows exact difficulty ranges and unique reshuffles',
    () {
      for (final tag in ['en', 'fr', 'ar']) {
        for (final pack in ReadyQuizPack.forLanguage(tag)) {
          final all = pack.availableIds(QuizPackDifficulty.all);
          final easy = pack.availableIds(QuizPackDifficulty.easy);
          final medium = pack.availableIds(QuizPackDifficulty.medium);
          final hard = pack.availableIds(QuizPackDifficulty.hard);
          expect(all, [for (var n = 1; n <= 100; n++) '${pack.id}-$n']);
          expect([easy.length, medium.length, hard.length], [34, 33, 33]);
          expect([...easy, ...medium, ...hard], all);
          for (final count in ReadyQuizPack.lengths) {
            final first = pack.preview(
              count: count,
              difficulty: QuizPackDifficulty.hard,
            );
            final next = pack.preview(
              count: count,
              difficulty: QuizPackDifficulty.hard,
              previous: first,
            );
            expect(first.toSet(), hasLength(count));
            expect(next.toSet(), hasLength(count));
            expect(hard, containsAll(next));
            expect(
              next.toSet().difference(first.toSet()),
              hasLength(count.clamp(0, 33 - count)),
            );
          }
        }
      }
    },
  );

  test('flag quiz IDs follow the same fixed catalog as web', () {
    final countries = {
      for (var n = 1; n <= 100; n++)
        quizFlagCountry('flag-${n.toString().padLeft(3, '0')}'),
    };
    expect(countries, hasLength(100));
    expect(countries, isNot(contains(null)));
    expect(Flag.flagsCode, containsAll(countries));
    expect(quizFlagCountry('flag-001'), 'us');
    expect(quizFlagCountry('flag-003'), 'mx');
    expect(quizFlagCountry('flag-060'), 'ma');
    expect(quizFlagCountry('flag-100'), 'nz');
    for (final invalid in [
      null,
      1,
      'flag-000',
      'flag-101',
      'flag-1',
      'flag-001\n',
    ]) {
      expect(quizFlagCountry(invalid), isNull);
    }
  });

  test('each flag has a distinct, localized design-only clue', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final labels = lookupAppLocalizations(locale);
      final descriptions = [
        for (var n = 1; n <= 100; n++)
          quizFlagDescription(
            labels,
            quizFlagCountry('flag-${n.toString().padLeft(3, '0')}')!,
          ),
      ];
      expect(descriptions.toSet(), hasLength(100));
      expect(descriptions, isNot(contains(labels.quizFlagClue)));
      expect(
        descriptions.every((description) => description.trim().length > 15),
        isTrue,
      );
      expect(quizFlagDescription(labels, 'unknown'), labels.quizFlagClue);
    }
    expect(
      quizFlagDescription(lookupAppLocalizations(const Locale('en')), 'ma'),
      'Red field with a green outlined five-pointed star in the centre.',
    );
  });

  test('quiz rotation prefers unseen IDs and isolates difficulty cycles', () {
    final pack = ReadyQuizPack.forLanguage('en').first;
    const difficulty = QuizPackDifficulty.easy;
    var state = const QuizRotation();
    // Reopening after each confirmed run must not repeat an earlier set.
    for (var run = 0; run < 6; run++) {
      final ids = state.preview(pack, 5, difficulty);
      expect(ids.toSet(), hasLength(5));
      expect(pack.availableIds(difficulty), containsAll(ids));
      expect(ids.toSet().intersection(state.used), isEmpty);
      state = state.confirmed(pack, difficulty, ids);
    }
    final hardIds = state.preview(pack, 5, QuizPackDifficulty.hard);
    state = state.confirmed(pack, QuizPackDifficulty.hard, hardIds);
    final next = state.preview(pack, 5, difficulty);
    final reset = state.confirmed(pack, difficulty, next);
    expect(reset.used, containsAll(hardIds));
    expect(reset.last, next.toSet());
    expect(QuizRotation.key('a:b', 'c'), isNot(QuizRotation.key('a', 'b:c')));
    final wide = state.preview(pack, 20, difficulty, excluded: next);
    expect(wide.toSet(), hasLength(20));
    expect(wide.toSet().intersection(next.toSet()), isEmpty);
  });

  testWidgets('flag quiz shows a clue without naming the answer', (
    tester,
  ) async {
    final transport = MockClient((_) async => http.Response('', 404));
    addTearDown(transport.close);
    final quiz = {
      'id': 'flag-quiz',
      'type': 'QUIZ_ROUND',
      'authorId': 'host',
      'prompt': 'Which country’s flag is this?',
      'options': ['United States', 'Canada'],
      'flagAssetId': 'flag-001',
    };
    final voice = _ConnectedVoice(RoomApi(_api(transport)))
      ..roomId = 'room-1'
      ..fresh = true;
    addTearDown(voice.dispose);
    Future<void> render(Object? asset) async {
      voice.joined = JoinedRoom.fromJson(
        _snapshot(role: 'SPEAKER', activity: {...quiz, 'flagAssetId': asset}),
      );
      await tester.pumpWidget(
        _app(LiveActivityPanel(voice, voice.joined!, 'speaker')),
      );
      await tester.pumpAndSettle();
    }

    final answers = [
      for (var i = 0; i < 2; i++) find.byKey(ValueKey('activity-answer-$i')),
    ];
    bool enabled(Finder finder) {
      expect(finder, findsOneWidget);
      return tester.widget<OutlinedButton>(finder).onPressed != null;
    }

    await render('flag-001');
    expect(find.byType(Flag), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Red and white stripes with a blue rectangle full of white stars in the top left.',
      ),
      findsOneWidget,
    );
    expect(answers.every(enabled), isTrue);
    await render('flag-002');
    expect(
      find.bySemanticsLabel(
        'Two red sides and a white centre with a red maple leaf.',
      ),
      findsOneWidget,
    );
    await render('flag-060');
    expect(
      find.bySemanticsLabel(
        'Red field with a green outlined five-pointed star in the centre.',
      ),
      findsOneWidget,
    );
    await render('flag-999');
    expect(find.byType(Flag), findsNothing);
    expect(find.text('Flag unavailable for this question.'), findsOneWidget);
    expect(answers.every((answer) => !enabled(answer)), isTrue);
    await render(null);
    expect(find.text('Flag unavailable for this question.'), findsNothing);
    expect(answers.every(enabled), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'quiz history persists after confirmed starts, not previews or refused starts',
    (tester) async {
      final history = <String, Map<String, Object?>>{};
      final writes = <String>[];
      const channel = MethodChannel('sadafm/quiz_rotation');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'read') return history[call.arguments] ?? {};
        final args = Map<String, Object?>.from(call.arguments as Map);
        final key = args.remove('key') as String;
        writes.add(key);
        history[key] = args;
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final starts = <Set<String>>[];
      var refuse = false;
      final transport = MockClient((request) async {
        if (request.method == 'POST') {
          final body = jsonDecode(request.body) as Map;
          final selection = body['quizPackSelection'] as Map;
          starts.add((selection['questionIds'] as List).cast<String>().toSet());
          return http.Response('{}', refuse ? 400 : 200);
        }
        return http.Response(jsonEncode(_snapshot()), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..fresh = true
        ..joined = JoinedRoom.fromJson(_snapshot());
      addTearDown(voice.dispose);
      final session = _QuizSession();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sessionProvider.overrideWith(() => session)],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  if (!ref.watch(sessionProvider).hasValue) {
                    return const SizedBox();
                  }
                  return FilledButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => ActivityEditor(voice, [
                        RoomActivity.quiz,
                      ], roomLanguage: 'en'),
                    ),
                    child: const Text('Open quiz'),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> open() async {
        await tester.tap(find.text('Open quiz'));
        await tester.pumpAndSettle();
      }

      Future<void> start() async {
        await tester.tap(find.text('Start an activity'));
        await tester.pumpAndSettle();
      }

      await open();
      expect(writes, isEmpty);
      await start();
      expect(writes, ['quiz-account-a:capital-cities']);
      await open();
      refuse = true;
      await start();
      expect(writes, hasLength(1));
      expect(starts[1].intersection(starts[0]), isEmpty);
      refuse = false;
      await start();
      expect(writes, hasLength(2));
      expect(
        starts[2],
        starts[1],
      ); // A failed submission keeps exactly the selected draft.
      session.switchAccount('quiz-account-b');
      await tester.pumpAndSettle();
      await open();
      await start();
      expect(writes.last, 'quiz-account-b:capital-cities');
      expect(starts.last, starts.first);
      expect(tester.takeException(), isNull);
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
      ..fresh = true
      ..joined = JoinedRoom.fromJson(_snapshot());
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
    await tester.tap(find.text('Write a quiz'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(3));
    await tester.enterText(find.byType(TextFormField).first, 'Keep this draft');
    await tester.tap(find.text('Ready-made'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write a quiz'));
    await tester.pumpAndSettle();
    expect(find.text('Keep this draft'), findsOneWidget);
    await tester.tap(find.text('Ready-made'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Capital cities'));
    await tester.pumpAndSettle();
    expect(find.text('Browse question packs'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Flags');
    await tester.pumpAndSettle();
    expect(find.text('Landmark trail'), findsNothing);
    await tester.tap(find.text('Flags & countries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start an activity'));
    await tester.pumpAndSettle();
    final start = requests.singleWhere((request) => request.method == 'POST');
    expect(start.url.path, '/api/v1/voice-rooms/room-1/activity');
    expect(jsonDecode(start.body), {
      'type': 'QUIZ_ROUND',
      'quizPackSelection': {
        'packId': 'flag-clues',
        'questionIds': [for (var i = 1; i <= 5; i++) 'flag-clues-$i'],
      },
    });
  });

  testWidgets(
    'ready quiz changes length and difficulty, shuffles, and sends only valid IDs',
    (tester) async {
      final requests = <http.Request>[];
      final transport = MockClient((request) async {
        requests.add(request);
        if (request.method == 'POST') return http.Response('{}', 200);
        return http.Response(jsonEncode(_snapshot()), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..fresh = true
        ..joined = JoinedRoom.fromJson(_snapshot());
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
      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tapVisible(find.text('Open editor'));
      await tapVisible(find.text('Quiz options'));
      await tapVisible(find.text('20'));
      await tapVisible(find.text('Hard'));
      expect(find.text('20 questions'), findsOneWidget);
      await tapVisible(find.text('Shuffle questions'));
      expect(find.text('New question set ready'), findsOneWidget);
      expect(requests, isEmpty);
      await tapVisible(find.text('Start an activity'));
      final start = requests.singleWhere((request) => request.method == 'POST');
      final payload = jsonDecode(start.body) as Map;
      expect(payload.keys, ['type', 'quizPackSelection']);
      expect(payload['type'], 'QUIZ_ROUND');
      final selected = payload['quizPackSelection'] as Map;
      expect(selected['packId'], 'capital-cities');
      final ids = (selected['questionIds'] as List).cast<String>();
      expect(ids.toSet(), hasLength(20));
      expect(
        ReadyQuizPack.forLanguage('en').first
            .availableIds(QuizPackDifficulty.hard),
        containsAll(ids),
      );
      expect(
        ids.toSet().difference({
          for (var n = 68; n <= 87; n++) 'capital-cities-$n',
        }),
        hasLength(13),
      );
    },
  );

  testWidgets(
    'custom quiz sends questions in order and validates each answer',
    (tester) async {
      final requests = <http.Request>[];
      final transport = MockClient((request) async {
        requests.add(request);
        if (request.method == 'POST') return http.Response('{}', 200);
        return http.Response(jsonEncode(_snapshot()), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..fresh = true
        ..joined = JoinedRoom.fromJson(_snapshot());
      addTearDown(voice.dispose);

      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => FilledButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => ActivityEditor(voice, [RoomActivity.quiz]),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      );
      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tapVisible(find.text('Open editor'));
      final add = find.text('Add a question');
      await tapVisible(add);
      await tapVisible(add);

      final fields = find.byType(TextFormField);
      final values = [
        'First question',
        'First answer',
        ' FIRST ANSWER ',
        'Remove this question',
        'Old one',
        'Old two',
        'Final question',
        'Wrong',
        'Right',
      ];
      for (var i = 0; i < values.length; i++) {
        final field = fields.at(i);
        await tester.ensureVisible(field);
        await tester.enterText(field, values[i]);
      }
      await tapVisible(find.byTooltip('Remove question 2'));
      expect(find.text('Remove this question'), findsNothing);
      expect(find.text('Final question'), findsOneWidget);
      final submit = find.text('Start an activity');
      await tapVisible(submit);
      expect(find.text('Enter two different answers.'), findsOneWidget);
      expect(requests, isEmpty);
      await tester.ensureVisible(fields.at(2));
      await tester.enterText(fields.at(2), 'Second answer');

      final answers = find.byType(DropdownButtonFormField<int>);
      await tapVisible(answers.at(0));
      await tapVisible(find.text('Option 1').last);
      await tapVisible(answers.at(1));
      await tapVisible(find.text('Option 2').last);
      await tapVisible(submit);

      final post = requests.singleWhere((r) => r.method == 'POST');
      expect(post.url.path, '/api/v1/voice-rooms/room-1/activity');
      expect(jsonDecode(post.body), {
        'type': 'QUIZ_ROUND',
        'prompt': 'First question',
        'options': ['First answer', 'Second answer'],
        'answerIndex': 0,
        'quizChain': {
          'categoryLabel': 'Quick quiz',
          'items': [
            {
              'prompt': 'Final question',
              'options': ['Wrong', 'Right'],
              'answerIndex': 1,
            },
          ],
        },
      });
      expect(tester.takeException(), isNull);
    },
  );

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
      final answers = [
        for (var i = 0; i < 3; i++) find.byKey(ValueKey('activity-answer-$i')),
      ];
      for (final answer in answers) {
        expect(answer, findsOneWidget);
        expect(tester.getSize(answer).width, greaterThan(200));
        expect(tester.getSize(answer).height, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getTopLeft(answers[0]).dy,
        lessThan(tester.getTopLeft(answers[1]).dy),
      );
      expect(
        tester.getSize(answers[0]).width,
        tester.getSize(answers[1]).width,
      );
      expect(find.text('Question 2 of 5'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const ValueKey('activity-round-progress')),
            )
            .value,
        .4,
      );
      expect(find.byIcon(Icons.close), findsNothing);

      engagement['activity'] = {
        ...engagement['activity'] as Map<String, dynamic>,
        'answerIndex': 0,
      };
      voice.joined = JoinedRoom.fromJson(snapshot);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      for (final answer in answers) {
        expect(answer, findsNothing);
      }
      Material surface(int index) => tester.widget<Material>(
        find.descendant(
          of: find.byKey(ValueKey('revealed-answer-$index')),
          matching: find.byType(Material),
        ),
      );
      final context = tester.element(find.byType(LiveActivityPanel));
      final colors = Theme.of(context).colorScheme;
      expect(surface(0).color, SadaAccent.positive.colors(colors).container);
      expect(surface(1).color, colors.errorContainer);
      expect(surface(2).color, colors.surfaceContainer);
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

  test(
    'ready-made non-quiz packs retain all web modes and language variants',
    () async {
      // Earlier smart editor widget tests load local assets in FakeAsync.
      // Do not reuse their cached Future in this plain asynchronous test.
      rootBundle.clear();
      final ids = <String>{};
      var itemCount = 0;
      for (final tag in ['en', 'fr-CA', 'ar_MA']) {
        for (final mode in RoomActivity.values.where(
          (mode) => mode != RoomActivity.quiz,
        )) {
          final packs = await ReadyGamePack.load(
            rootBundle,
            mode: mode.code,
            language: tag,
          );
          expect(packs, hasLength(4));
          for (final pack in packs) {
            expect(ids.add(pack.id), isTrue);
            expect(pack.categoryId, isNotEmpty);
            expect(
              pack.items.map((item) => item.difficulty).toSet(),
              GamePackDifficulty.values.toSet(),
            );
            for (final item in pack.items) {
              itemCount++;
              final limits = switch (mode) {
                RoomActivity.hotSeat => [200],
                RoomActivity.story => [160],
                RoomActivity.word => [200, 120],
                RoomActivity.truths => [140, 140, 140],
                RoomActivity.poll => [140, 60, 60],
                _ => throw StateError('Unexpected mode'),
              };
              expect(item.fields.length, limits.length);
              for (final (index, field) in item.fields.indexed) {
                expect(field.trim(), isNotEmpty);
                expect(field.length, lessThanOrEqualTo(limits[index]));
              }
              if (mode == RoomActivity.truths) {
                expect(item.oddIndex, inInclusiveRange(0, 2));
              }
            }
          }
        }
      }
      expect(ids, hasLength(60));
      expect(itemCount, 540);
      expect(
        await ReadyGamePack.load(rootBundle, mode: 'POLL', language: 'es'),
        isEmpty,
      );
    },
  );

  testWidgets(
    'word pack asks before replacing a draft and starts five curated clues',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 720);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final source = await tester.runAsync(
        () =>
            rootBundle.loadString('assets/activities/ready_game_packs_en.json'),
      );
      final bundle = _ReadyGameTestBundle(source!);
      final packs = await ReadyGamePack.load(
        bundle,
        mode: 'WORD_CHALLENGE',
        language: 'en',
      );
      final items = packs.first.items.take(5).toList();
      final requests = <http.Request>[];
      final transport = MockClient((request) async {
        requests.add(request);
        if (request.method == 'POST') return http.Response('{}', 200);
        return http.Response(jsonEncode(_snapshot(activity: _activity())), 200);
      });
      addTearDown(transport.close);
      final voice = _ConnectedVoice(RoomApi(_api(transport)))
        ..roomId = 'room-1'
        ..fresh = true
        ..joined = JoinedRoom.fromJson(_snapshot());
      addTearDown(voice.dispose);

      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => FilledButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => DefaultAssetBundle(
                  bundle: bundle,
                  child: ActivityEditor(voice, [
                    RoomActivity.word,
                  ], roomLanguage: 'en'),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      final firstInput = find.byType(TextFormField).first;
      await tester.enterText(firstInput, 'Keep my draft');
      final browse = find.text('Browse activity packs');
      Future<void> choose() async {
        await tester.ensureVisible(browse);
        await tester.tap(browse);
        await tester.pumpAndSettle();
        final search = find.byKey(const ValueKey('activity-pack-search'));
        await tester.enterText(search, 'not-a-real-pack');
        await tester.pumpAndSettle();
        expect(find.text(packs.first.title).hitTestable(), findsNothing);
        await tester.enterText(search, packs.first.title);
        await tester.pumpAndSettle();
        final tile = find.text(packs.first.title).hitTestable().last;
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use five clues').hitTestable());
        await tester.pumpAndSettle();
      }

      await choose();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Keep my draft'), findsOneWidget);
      expect(requests, isEmpty);
      await choose();
      await tester.tap(find.widgetWithText(FilledButton, 'Use pack'));
      await tester.pumpAndSettle();
      expect(find.text(items.first.fields.first), findsOneWidget);
      expect(requests, isEmpty);
      await tester.tap(find.text('Start an activity'));
      await tester.pumpAndSettle();
      final start = requests.singleWhere((request) => request.method == 'POST');
      expect(start.url.path, '/api/v1/voice-rooms/room-1/activity');
      expect(jsonDecode(start.body), {
        'type': 'WORD_CHALLENGE',
        'prompt': items.first.fields[0],
        'answerText': items.first.fields[1],
        'wordChain': {
          'categoryLabel': packs.first.title,
          'items': [
            for (final item in items.skip(1))
              {'prompt': item.fields[0], 'answerText': item.fields[1]},
          ],
        },
      });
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
      ..fresh = true
      ..joined = JoinedRoom.fromJson(_snapshot());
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
