import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _speaker(String id, String name) => {
  'userId': id,
  'displayName': name,
  'avatarUrl': null,
  'nativeLanguage': 'en',
  'isReconnecting': false,
};

Map<String, dynamic> _snapshot({
  List<String> listeners = const ['listener-1'],
  bool hasMore = false,
  String? nextCursor,
  String role = 'HOST',
}) => {
  'role': role,
  'isModerator': false,
  'room': {
    'id': 'room-1',
    'title': 'Practice',
    'topic': '',
    'hostId': 'host',
    'targetLanguage': 'ar',
    'nativeLanguage': 'en',
    'maxStageSeats': 4,
    'participantCount': listeners.length + 1,
    'host': {'userId': 'host', 'displayName': 'Host'},
  },
  'snapshot': {
    'speakers': [_speaker('host', 'Host')],
    'audienceCount': listeners.length,
    'audience': {
      'audiencePreview': [
        for (final (index, id) in listeners.indexed.take(20))
          _speaker(id, 'Listener ${index + 1}'),
      ],
      'hasMoreAudience': hasMore,
      'nextCursor': nextCursor,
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

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);

  @override
  bool get connected => true;
}

void main() {
  test(
    'audience cursors and kick use the supplied authenticated routes',
    () async {
      final requests = <http.Request>[];
      final api = RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((request) async {
            requests.add(request);
            if (request.method == 'GET' &&
                request.url.path.endsWith('/audience')) {
              return http.Response(
                jsonEncode({
                  'audiencePreview': [_speaker('listener-2', 'Listener 2')],
                  'hasMoreAudience': false,
                  'nextCursor': null,
                }),
                200,
              );
            }
            if (request.method == 'GET') return http.Response('[]', 200);
            return http.Response('', 204);
          }),
          accessToken: () async => 'token',
        ),
      );

      await api.audience('room-1', cursor: 'listener-1');
      await api.participants('room-1');
      await api.kickParticipant('room-1', 'listener-2');

      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        [
          'GET /api/v1/voice-rooms/room-1/participants/audience',
          'GET /api/v1/voice-rooms/room-1/participants',
          'DELETE /api/v1/voice-rooms/room-1/participants/listener-2',
        ],
      );
      expect(requests.first.url.queryParameters, {'cursor': 'listener-1'});
      expect(
        requests.every(
          (request) => request.headers['authorization'] == 'Bearer token',
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'audience sheet paginates, keeps loaded rows and retries a failed page',
    (tester) async {
      var pageAttempts = 0;
      final voice = _ConnectedVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient((request) async {
              if (request.method == 'GET' &&
                  request.url.path.endsWith('/participants/snapshot')) {
                return http.Response(
                  jsonEncode(
                    _snapshot(
                      listeners: [
                        'listener-1',
                        ...List.generate(20, (i) => 'pending-$i'),
                      ],
                      hasMore: true,
                      nextCursor: 'cursor-20',
                    ),
                  ),
                  200,
                );
              }
              if (request.url.path.endsWith('/participants/audience')) {
                pageAttempts++;
                if (pageAttempts == 1) return http.Response('', 503);
                return http.Response(
                  jsonEncode({
                    'audiencePreview': [_speaker('listener-21', 'Listener 21')],
                    'hasMoreAudience': false,
                    'nextCursor': null,
                  }),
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

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: voice,
              builder: (context, _) => SingleChildScrollView(
                child: StagePeople(
                  voice: voice,
                  room: voice.joined!,
                  currentUserId: 'host',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('View all listeners'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Listener 1'),
        ),
        findsOneWidget,
      );

      await tester.drag(find.byType(ListView).last, const Offset(0, -1600));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Load more'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't load the listener list. Try again."),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, 1600));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('room-audience-member-listener-1')),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -1600));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(pageAttempts, 2);
      expect(find.text('Listener 21'), findsOneWidget);
      expect(
        find.text("Couldn't load the listener list. Try again."),
        findsNothing,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, 1600));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('room-audience-member-listener-1')),
        findsOneWidget,
      );
    },
  );

  testWidgets('open audience follows stage movement, search and role changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var listeners = List.generate(12, (index) => 'listener-${index + 1}');
    var onStage = <String>[];
    var role = 'HOST';
    var audienceRequests = 0;
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((request) async {
            if (request.url.path.endsWith('/snapshot')) {
              final data = _snapshot(listeners: listeners, role: role);
              data['snapshot']['speakers'] = [
                _speaker('host', 'Host'),
                for (final id in onStage) _speaker(id, 'Moved to stage'),
              ];
              return http.Response(jsonEncode(data), 200);
            }
            audienceRequests++;
            return http.Response('', 503);
          }),
          accessToken: () async => 'token',
        ),
      ),
    )..roomId = 'room-1';
    addTearDown(voice.dispose);
    await voice.refresh();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: Scaffold(
          body: RoomAudienceSheet(
            voice: voice,
            room: voice.joined!,
            currentUserId: 'host',
            imageOrigin: null,
          ),
        ),
      ),
    );
    final field = find.byType(TextFormField);
    expect(field, findsOneWidget);
    await tester.enterText(field, 'Listener 1');
    await tester.pumpAndSettle();
    final editor = tester.widget<EditableText>(find.byType(EditableText));
    expect(
      find.byKey(const ValueKey('room-audience-member-listener-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('room-audience-member-listener-2')),
      findsNothing,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller,
      same(editor.controller),
    );
    expect(editor.focusNode.hasFocus, isTrue);
    expect(editor.controller.text, 'Listener 1');
    expect(tester.takeException(), isNull);

    tester.view.viewInsets = FakeViewPadding.zero;
    listeners = listeners.where((id) => id != 'listener-1').toList();
    onStage = ['listener-1'];
    role = 'LISTENER';
    await voice.refresh();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('room-audience-member-listener-1')),
      findsNothing,
    );
    expect(find.byTooltip('Manage Listener 1'), findsNothing);
    expect(editor.controller.text, 'Listener 1');
    expect(
      audienceRequests,
      0,
      reason: 'snapshot updates must not reload pages',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('audience pagination fits a small Arabic dark sheet', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((request) async {
            if (request.url.path.endsWith('/participants/snapshot')) {
              return http.Response(
                jsonEncode(_snapshot(hasMore: true, nextCursor: 'cursor-1')),
                200,
              );
            }
            return http.Response('', 503);
          }),
          accessToken: () async => 'token',
        ),
      ),
    )..roomId = 'room-1';
    addTearDown(voice.dispose);
    await voice.refresh();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.green,
            brightness: Brightness.dark,
          ),
        ),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: voice,
            builder: (context, _) => SingleChildScrollView(
              child: StagePeople(
                voice: voice,
                room: voice.joined!,
                currentUserId: 'host',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('عرض جميع المستمعين'));
    await tester.pumpAndSettle();

    final loadMore = find.text('تحميل المزيد');
    expect(loadMore, findsOneWidget);
    expect(tester.getRect(loadMore).bottom, lessThanOrEqualTo(640));
    await tester.tap(loadMore);
    await tester.pumpAndSettle();
    expect(
      find.text('تعذّر تحميل قائمة المستمعين. حاول مجددًا.'),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('host confirms kick, then reconciles a committed removal', (
    tester,
  ) async {
    var listeners = <String>['listener-1'];
    final calls = <String>[];
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((request) async {
            calls.add('${request.method} ${request.url.path}');
            if (request.method == 'DELETE') {
              listeners = [];
              return http.Response('unavailable', 503);
            }
            if (request.url.path.endsWith('/participants/snapshot')) {
              return http.Response(
                jsonEncode(_snapshot(listeners: listeners)),
                200,
              );
            }
            if (request.url.path.endsWith('/participants')) {
              return http.Response(
                jsonEncode([
                  {
                    'userId': 'host',
                    'role': 'HOST',
                    'status': 'ACTIVE',
                    'isModerator': false,
                  },
                  for (final id in listeners)
                    {
                      'userId': id,
                      'role': 'LISTENER',
                      'status': 'ACTIVE',
                      'isModerator': false,
                    },
                ]),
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

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: voice,
            builder: (context, _) => SingleChildScrollView(
              child: StagePeople(
                voice: voice,
                room: voice.joined!,
                currentUserId: 'host',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('View all listeners'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Manage Listener 1').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove and ban'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Listener 1?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(calls, ['GET /api/v1/voice-rooms/room-1/participants/snapshot']);

    await tester.tap(find.byTooltip('Manage Listener 1').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove and ban'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove and ban'));
    await tester.pumpAndSettle();

    expect(listeners, isEmpty);
    expect(calls, [
      'GET /api/v1/voice-rooms/room-1/participants/snapshot',
      'DELETE /api/v1/voice-rooms/room-1/participants/listener-1',
      'GET /api/v1/voice-rooms/room-1/participants',
      'GET /api/v1/voice-rooms/room-1/participants/snapshot',
    ]);
    expect(find.text('Listener 1 was removed from the room.'), findsOneWidget);
  });

  test(
    'a denied kick keeps the room participant and exposes failure',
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
              if (request.url.path.endsWith('/participants')) {
                return http.Response(
                  jsonEncode([
                    {
                      'userId': 'host',
                      'role': 'HOST',
                      'status': 'ACTIVE',
                      'isModerator': false,
                    },
                    {
                      'userId': 'listener-1',
                      'role': 'LISTENER',
                      'status': 'ACTIVE',
                      'isModerator': false,
                    },
                  ]),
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

      expect(await voice.kickParticipant('host', 'listener-1'), isFalse);
      expect(voice.joined!.audience.single.id, 'listener-1');
      expect(voice.error, isA<ApiFailure>());
    },
  );

  testWidgets('listeners can open the complete audience list', (tester) async {
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((request) async {
            if (request.url.path.endsWith('/participants/snapshot')) {
              return http.Response(
                jsonEncode(_snapshot(role: 'LISTENER')),
                200,
              );
            }
            return http.Response('', 503);
          }),
          accessToken: () async => 'token',
        ),
      ),
    )..roomId = 'room-1';
    addTearDown(voice.dispose);
    await voice.refresh();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: voice,
            builder: (context, _) => SingleChildScrollView(
              child: StagePeople(
                voice: voice,
                room: voice.joined!,
                currentUserId: 'listener-1',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('View all listeners'));
    await tester.pumpAndSettle();

    expect(find.byType(RoomAudienceSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Listener 1'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
