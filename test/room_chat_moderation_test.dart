import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/live_room_screen.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);
  @override
  bool get connected => true;
}

class _ChatProfileController extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('host', 'Host', 'host', 'en', [], '', null);
}

Map<String, dynamic> _snapshot({
  String role = 'HOST',
  required List<Map<String, dynamic>> comments,
  required List<String> mutedUsers,
  String? topic,
}) => {
  'role': role,
  'isModerator': role == 'SPEAKER',
  'room': {
    'id': 'room',
    'title': 'Practice',
    'topic': '',
    'targetLanguage': 'ar',
    'participantCount': 3,
    'maxStageSeats': 4,
    'hostId': 'host',
  },
  'snapshot': {
    'speakers': [
      {'userId': 'host', 'displayName': 'Host'},
      {'userId': 'bob', 'displayName': 'Bob'},
    ],
    'moderators': [],
    'hostMuted': [],
    'handRaiseProfiles': [],
    'handRaiseQueue': [],
    'pendingInvites': [],
    'audience': {'audiencePreview': []},
    'chat': {
      'comments': comments,
      'topic': topic,
      'muted': false,
      'mutedUsers': mutedUsers,
      'reactions': [],
    },
    'engagement': {},
  },
};

void main() {
  test('chat moderation uses the service methods and paths', () async {
    final requests = <http.Request>[];
    final api = RoomApi(
      ApiClient(
        origin: Uri.https('rooms.test'),
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('', 204);
        }),
        accessToken: () async => 'token',
      ),
    );

    await api.deleteComment('room', 'comment');
    await api.muteCommenter('room', 'member', true);
    await api.muteCommenter('room', 'member', false);
    await api.pinChatTopic('room', 'Travel');
    await api.clearChatTopic('room');
    await api.pinComment('room', 'comment', true);
    await api.pinComment('room', 'comment', false);

    expect(requests.map((r) => '${r.method} ${r.url.path}').toList(), [
      'DELETE /api/v1/voice-rooms/room/comments/comment',
      'POST /api/v1/voice-rooms/room/comments/mute/member',
      'DELETE /api/v1/voice-rooms/room/comments/mute/member',
      'PUT /api/v1/voice-rooms/room/comments/topic',
      'DELETE /api/v1/voice-rooms/room/comments/topic',
      'PUT /api/v1/voice-rooms/room/comments/comment/pin',
      'DELETE /api/v1/voice-rooms/room/comments/comment/pin',
    ]);
    expect(
      requests.every((r) => r.headers['authorization'] == 'Bearer token'),
      isTrue,
    );
    expect(jsonDecode(requests[3].body), {'text': 'Travel'});
  });

  testWidgets('host manages pinned chat state with server reconciliation', (
    tester,
  ) async {
    final comments = <Map<String, dynamic>>[
      {
        'id': 'comment',
        'authorId': 'bob',
        'type': 'TEXT',
        'content': 'Good morning',
        'pinnedAt': null,
      },
    ];
    final mutedUsers = <String>[];
    final mutations = <String>[];
    String? topic;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (request.method == 'GET' && path.endsWith('/participants/snapshot')) {
        return http.Response(
          jsonEncode(
            _snapshot(comments: comments, mutedUsers: mutedUsers, topic: topic),
          ),
          200,
        );
      }
      mutations.add('${request.method} $path');
      switch ((request.method, path)) {
        case ('PUT', '/api/v1/voice-rooms/room/comments/comment/pin'):
          comments.single['pinnedAt'] = '2026-12-11T00:00:00Z';
        case ('DELETE', '/api/v1/voice-rooms/room/comments/comment/pin'):
          comments.single['pinnedAt'] = null;
        case ('POST', '/api/v1/voice-rooms/room/comments/mute/bob'):
          mutedUsers.add('bob');
        case ('DELETE', '/api/v1/voice-rooms/room/comments/mute/bob'):
          mutedUsers.remove('bob');
        case ('DELETE', '/api/v1/voice-rooms/room/comments/comment'):
          comments.clear();
        case ('PUT', '/api/v1/voice-rooms/room/comments/topic'):
          topic =
              (jsonDecode(request.body) as Map<String, dynamic>)['text']
                  as String;
        case ('DELETE', '/api/v1/voice-rooms/room/comments/topic'):
          topic = null;
        default:
          return http.Response('', 403);
      }
      return http.Response('', 204);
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
          ..fresh = true;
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
              child: LiveConversation(
                voice: voice,
                room: voice.joined!,
                myId: 'host',
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Comment actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin comment'));
    await tester.pumpAndSettle();
    expect(voice.joined!.messages.single.pinned, isTrue);

    await tester.tap(find.byTooltip('Comment actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mute in chat'));
    await tester.pumpAndSettle();
    expect(
      find.text('This person won’t be able to comment until the room ends.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Mute'));
    await tester.pumpAndSettle();
    expect(voice.joined!.mutedCommenters, ['bob']);
    await tester.tap(find.text('Allow comments'));
    await tester.pumpAndSettle();
    expect(voice.joined!.mutedCommenters, isEmpty);

    await tester.tap(find.byTooltip('Comment actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete comment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(voice.joined!.messages, hasLength(1));

    await tester.tap(find.byTooltip('Set topic'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('room-chat-topic')),
      'Practice the past tense',
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('room-chat-topic')))
          .controller!
          .text,
      'Practice the past tense',
    );
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(mutations, contains('PUT /api/v1/voice-rooms/room/comments/topic'));
    expect(voice.joined!.chatTopic, 'Practice the past tense');
    expect(find.text('Practice the past tense'), findsOneWidget);

    await tester.tap(find.byTooltip('Comment actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete comment'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(voice.joined!.messages, isEmpty);

    await tester.tap(find.byTooltip('Edit topic'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear topic'));
    await tester.pumpAndSettle();
    expect(voice.joined!.chatTopic, isNull);

    expect(mutations, [
      'PUT /api/v1/voice-rooms/room/comments/comment/pin',
      'POST /api/v1/voice-rooms/room/comments/mute/bob',
      'DELETE /api/v1/voice-rooms/room/comments/mute/bob',
      'PUT /api/v1/voice-rooms/room/comments/topic',
      'DELETE /api/v1/voice-rooms/room/comments/comment',
      'DELETE /api/v1/voice-rooms/room/comments/topic',
    ]);
  });

  testWidgets('non-hosts do not get host-only comment controls', (
    tester,
  ) async {
    final voice =
        _ConnectedVoice(
            RoomApi(
              ApiClient(
                origin: Uri.https('rooms.test'),
                client: MockClient(
                  (_) async => http.Response(
                    jsonEncode(
                      _snapshot(
                        role: 'SPEAKER',
                        comments: [
                          {
                            'id': 'comment',
                            'authorId': 'bob',
                            'type': 'TEXT',
                            'content': 'Good morning',
                            'pinnedAt': null,
                          },
                        ],
                        mutedUsers: const [],
                      ),
                    ),
                    200,
                  ),
                ),
                accessToken: () async => 'token',
              ),
            ),
          )
          ..roomId = 'room'
          ..fresh = true;
    addTearDown(voice.dispose);
    await voice.refresh();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: LiveConversation(
            voice: voice,
            room: voice.joined!,
            myId: 'bob',
          ),
        ),
      ),
    );

    expect(find.byTooltip('Comment actions'), findsNothing);
    expect(find.byTooltip('Set topic'), findsNothing);
  });

  testWidgets('a failed room comment keeps its draft until retry succeeds', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 844);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);

    final comments = [
      for (var index = 0; index < 12; index++)
        {
          'id': 'existing-$index',
          'authorId': 'host',
          'type': 'TEXT',
          'content': 'Existing room comment $index',
          'pinnedAt': null,
        },
    ];
    final requests = <http.Request>[];
    var attempts = 0;
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET' &&
            request.url.path.endsWith('/participants/snapshot')) {
          return http.Response(
            jsonEncode(_snapshot(comments: comments, mutedUsers: [])),
            200,
          );
        }
        if (request.method == 'GET' &&
            request.url.path.endsWith('/voice-rooms/room')) {
          return http.Response(
            jsonEncode(_snapshot(comments: comments, mutedUsers: [])['room']),
            200,
          );
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/comments')) {
          attempts++;
          if (attempts == 1) return http.Response('', 503);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          comments.add({
            'id': 'comment-$attempts',
            'authorId': 'host',
            'type': body['type'],
            'content': body['content'],
            'pinnedAt': null,
          });
          return http.Response('', 201);
        }
        return http.Response('', 404);
      }),
      accessToken: () async => 'token',
    );
    addTearDown(api.client.close);
    final voice = _ConnectedVoice(RoomApi(api))
      ..roomId = 'room'
      ..fresh = true;
    addTearDown(voice.dispose);
    await voice.refresh();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          roomClientProvider.overrideWithValue(api),
          liveVoiceProvider.overrideWithValue(voice),
          memberProfileProvider.overrideWith(_ChatProfileController.new),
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
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LiveRoomScreen('room'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('live-room-expanded-content')),
      findsOneWidget,
    );

    final composer = find.byType(TextField);
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(composer, findsOneWidget);
    expect(tester.getRect(composer).bottom, lessThan(544));

    final semantics = tester.ensureSemantics();
    final roomTitleSemantics = tester.getSemantics(find.text('Practice'));
    expect(roomTitleSemantics.label, 'Connected to Practice');
    expect(roomTitleSemantics.flagsCollection.isLiveRegion, isTrue);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();

    const draft = '  Practice the past tense  ';
    await tester.enterText(composer, draft);
    await tester.pump();
    expect(voice.draft, draft);
    expect(voice.fresh, isTrue);
    expect(voice.busy, isFalse);
    expect(tester.widget<TextField>(composer).controller!.text, draft);
    final sendButton = find.ancestor(
      of: find.byIcon(Icons.send),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(sendButton).onPressed, isNotNull);
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(voice.draft, draft);
    expect(tester.widget<TextField>(composer).controller!.text, draft);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('live-room-stacked-content')),
      findsOneWidget,
    );
    expect(voice.roomId, 'room');
    expect(voice.connected, isTrue);
    expect(tester.widget<TextField>(composer).controller!.text, draft);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );

    tester.view.physicalSize = const Size(900, 844);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('live-room-expanded-content')),
      findsOneWidget,
    );
    expect(voice.roomId, 'room');
    expect(voice.connected, isTrue);
    expect(tester.widget<TextField>(composer).controller!.text, draft);

    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(voice.draft, isEmpty);
    expect(voice.joined!.messages.last.content, draft.trim());
    final successfulPost = requests.lastWhere(
      (request) => request.method == 'POST',
    );
    expect(successfulPost.headers['authorization'], 'Bearer token');
    expect(jsonDecode(successfulPost.body), {
      'type': 'TEXT',
      'content': draft.trim(),
    });
  });
}
