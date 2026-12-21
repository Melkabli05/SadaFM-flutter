import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comments.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _ComposerVoice extends LiveVoice {
  _ComposerVoice(super.api);

  @override
  bool get connected => true;
}

Map<String, dynamic> _joinedRoom() => {
  'role': 'SPEAKER',
  'isModerator': false,
  'room': {
    'id': 'room-id',
    'title': 'Practice',
    'topic': '',
    'targetLanguage': 'en',
    'participantCount': 2,
    'hostId': 'host-id',
    'maxStageSeats': 4,
  },
  'maxStageSeats': 4,
  'snapshot': {
    'speakers': [],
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
    'engagement': {},
  },
};

void main() {
  testWidgets('expanded feed preserves history and offers a latest shortcut', (
    tester,
  ) async {
    final voice = _ComposerVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => http.Response('', 204)),
          accessToken: () async => 'token',
        ),
      ),
    )..fresh = true;
    addTearDown(voice.dispose);
    final messages = [
      for (var index = 0; index < 36; index++)
        {
          'id': 'comment-$index',
          'authorId': 'learner-id',
          'type': 'TEXT',
          'content':
              'Conversation message $index with enough detail to scroll.',
          'createdAt': DateTime.utc(2026, 12, 15, 10, index).toIso8601String(),
        },
    ];
    var roomData = _joinedRoom();
    roomData['snapshot']['chat']['comments'] = messages;
    var room = JoinedRoom.fromJson(roomData);
    late StateSetter updateRoom;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              updateRoom = setState;
              return Column(
                children: [
                  const Text('Stage summary'),
                  Expanded(
                    child: RoomComments(
                      voice: voice,
                      room: room,
                      myId: 'host-id',
                      nativeLanguage: 'fr',
                      expanded: true,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.pixels, position.minScrollExtent);
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final olderOffset = position.pixels;
    final oldest = find.text(
      'Conversation message 0 with enough detail to scroll.',
    );
    final readingPosition = tester.getTopLeft(oldest);

    roomData = _joinedRoom();
    roomData['snapshot']['chat']['comments'] = [
      ...messages,
      {
        'id': 'comment-new',
        'authorId': 'learner-id',
        'type': 'TEXT',
        'content': 'A new message arrived.',
        'createdAt': '2026-12-15T11:00:00Z',
      },
    ];
    updateRoom(() => room = JoinedRoom.fromJson(roomData));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('room-new-comments')), findsOneWidget);
    expect(position.pixels, olderOffset);
    expect(tester.getTopLeft(oldest), readingPosition);
    await tester.tap(find.byKey(const ValueKey('room-new-comments')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('room-new-comments')), findsNothing);
    expect(find.text('A new message arrived.'), findsOneWidget);
    expect(position.pixels, position.minScrollExtent);
  });

  testWidgets('mention suggestions insert the API span and survive editing', (
    tester,
  ) async {
    late Map<String, dynamic> postBody;
    final client = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/comments')) {
        postBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('', 201);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/snapshot')) {
        return http.Response(jsonEncode(_joinedRoom()), 200);
      }
      return http.Response('', 404);
    });
    final voice =
        _ComposerVoice(
            RoomApi(
              ApiClient(
                origin: Uri.https('rooms.test'),
                client: client,
                accessToken: () async => 'token',
              ),
            ),
          )
          ..roomId = 'room-id'
          ..fresh = true
          ..joined = JoinedRoom.fromJson(_joinedRoom());
    addTearDown(voice.dispose);
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: RoomCommentComposer(
              voice: voice,
              room: voice.joined!,
              myId: 'host-id',
              nativeLanguage: 'fr',
              participants: const [
                RoomSpeaker('learner-id', 'Nora', null, username: 'nora'),
              ],
              gifApiKey: '',
            ),
          ),
        ),
      ),
    );

    final composer = find.byKey(
      const ValueKey('room-comment-composer-room-id'),
    );
    await tester.enterText(composer, '  @no');
    await tester.pumpAndSettle();
    expect(find.text('Nora'), findsOneWidget);
    final suggestion = find.widgetWithText(TextButton, 'Nora');
    expect(tester.getSize(suggestion).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(suggestion);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(composer).controller!.text, '  @nora ');
    expect(voice.draftMentions.single.offset, 2);

    await tester.enterText(composer, '  @nora can you help?');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('room-send-comment')));
    await tester.pumpAndSettle();

    expect(postBody, {
      'type': 'TEXT',
      'content': '@nora can you help?',
      'mentions': [
        {
          'userId': 'learner-id',
          'offset': 0,
          'length': 5,
          'username': 'nora',
          'displayName': 'Nora',
        },
      ],
    });
    expect(voice.draft, isEmpty);
    expect(voice.draftMentions, isEmpty);
  });

  for (final supportsSearch in [true, false]) {
    testWidgets('mention beyond the room preview (search: $supportsSearch)', (
      tester,
    ) async {
      final data = _joinedRoom();
      final snapshot = data['snapshot'] as Map;
      snapshot['audience'] = {
        'audiencePreview': [
          {'userId': 'first-listener', 'displayName': 'First'},
        ],
        'hasMoreAudience': true,
        'nextCursor': 'listener-cursor',
      };
      final hits = <Uri>[];
      Map<String, dynamic>? body;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/participants/audience')) {
          hits.add(request.url);
          final cursor = request.url.queryParameters['cursor'];
          final more = supportsSearch && cursor == null;
          return http.Response(
            jsonEncode({
              if (supportsSearch) 'searchApplied': true,
              'audiencePreview': [
                if (!more)
                  {
                    'userId': 'late-id',
                    'displayName': 'Late Listener',
                    'username': 'late',
                  },
              ],
              'hasMoreAudience': more,
              'nextCursor': more ? 'search-cursor' : null,
            }),
            200,
          );
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/comments')) {
          body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('', 201);
        }
        if (request.url.path.endsWith('/snapshot')) {
          return http.Response(jsonEncode(data), 200);
        }
        return http.Response('', 404);
      });
      final voice =
          _ComposerVoice(
              RoomApi(
                ApiClient(
                  origin: Uri.https('rooms.test'),
                  client: client,
                  accessToken: () async => 'token',
                ),
              ),
            )
            ..roomId = 'room-id'
            ..fresh = true
            ..joined = JoinedRoom.fromJson(data);
      addTearDown(voice.dispose);
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomCommentComposer(
              voice: voice,
              room: voice.joined!,
              myId: 'host-id',
              nativeLanguage: 'en',
              participants: voice.joined!.audience,
              gifApiKey: 'configured',
            ),
          ),
        ),
      );
      final gif = find.text('Choose a GIF');
      expect(gif, findsNothing);
      await tester.tap(find.byKey(const ValueKey('room-comment-tools')));
      await tester.pumpAndSettle();
      expect(gif.hitTestable(), findsOneWidget);
      await tester.tap(find.text('Mention a participant'));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('room-comment-composer-room-id'));
      expect(tester.widget<TextField>(field).controller!.text, '@');
      await tester.enterText(field, '@la');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(field, '@lat');
      await tester.pump(const Duration(milliseconds: 150));
      expect(hits, isEmpty);
      await tester.pumpAndSettle();
      expect(hits.single.queryParameters, {'query': 'lat'});
      expect(
        find.byKey(const ValueKey('room-mention-choice-late-id')),
        findsNothing,
      );
      expect(gif, findsNothing);
      if (supportsSearch) {
        expect(find.byType(BottomSheet), findsNothing);
        await tester.tap(find.text('More matches'));
        await tester.pumpAndSettle();
        expect(hits.last.queryParameters, {
          'query': 'lat',
          'cursor': 'search-cursor',
        });
        await tester.tap(
          find.byKey(const ValueKey('room-mention-choice-late-id')),
        );
      } else {
        await tester.tap(find.text('More listeners'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Load more'));
        await tester.pumpAndSettle();
        expect(hits.last.queryParameters, {'cursor': 'listener-cursor'});
        await tester.tap(find.text('Late Listener'));
      }
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, '@late ');
      await tester.tap(find.byKey(const ValueKey('room-send-comment')));
      await tester.pumpAndSettle();
      expect(body?['mentions'], [
        {
          'userId': 'late-id',
          'offset': 0,
          'length': 5,
          'username': 'late',
          'displayName': 'Late Listener',
        },
      ]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('ambiguous send reconciles from the refreshed room snapshot', (
    tester,
  ) async {
    var roomData = _joinedRoom();
    final client = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/comments')) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        roomData['snapshot']['chat']['comments'].add({
          'id': 'comment-accepted',
          'authorId': 'host-id',
          'type': 'TEXT',
          'content': body['content'],
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        });
        return http.Response('', 503);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/snapshot')) {
        return http.Response(jsonEncode(roomData), 200);
      }
      return http.Response('', 404);
    });
    final voice =
        _ComposerVoice(
            RoomApi(
              ApiClient(
                origin: Uri.https('rooms.test'),
                client: client,
                accessToken: () async => 'token',
              ),
            ),
          )
          ..roomId = 'room-id'
          ..fresh = true
          ..joined = JoinedRoom.fromJson(roomData);
    addTearDown(voice.dispose);
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: RoomCommentComposer(
              voice: voice,
              room: voice.joined!,
              myId: 'host-id',
              nativeLanguage: 'fr',
              participants: const [],
              gifApiKey: '',
            ),
          ),
        ),
      ),
    );

    final composer = find.byKey(
      const ValueKey('room-comment-composer-room-id'),
    );
    await tester.enterText(composer, 'We can keep talking.');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('room-send-comment')));
    await tester.pumpAndSettle();

    expect(voice.joined!.messages.single.content, 'We can keep talking.');
    expect(voice.draft, isEmpty);
    expect(tester.widget<TextField>(composer).controller!.text, isEmpty);
  });
  for (final success in [true, false]) {
    testWidgets('GIF reply remains linked; HTTP success=$success', (
      tester,
    ) async {
      const original = RoomMessage(
        id: 'first-comment',
        author: 'other',
        content: 'Which phrase do you use?',
        type: 'TEXT',
        pinned: false,
      );
      const gif = RoomGif(
        id: 'test',
        title: 'Test GIF',
        previewUrl: 'https://static.klipy.com/test.jpg',
        url: 'https://static.klipy.com/test.gif',
        width: 320,
        height: 200,
      );
      Map<String, dynamic>? posted;
      final api = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path.endsWith('/comments')) {
          posted = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('', success ? 201 : 503);
        }
        return http.Response(jsonEncode(_joinedRoom()), 200);
      });
      final voice =
          _ComposerVoice(
              RoomApi(
                ApiClient(
                  origin: Uri.https('rooms.test'),
                  client: api,
                  accessToken: () async => 'token',
                ),
              ),
            )
            ..roomId = 'room-id'
            ..fresh = true
            ..joined = JoinedRoom.fromJson(_joinedRoom())
            ..draft = 'A draft worth keeping'
            ..draftReplyTo = original;
      addTearDown(voice.dispose);
      addTearDown(api.close);
      var cleared = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomCommentComposer(
              voice: voice,
              room: voice.joined!,
              myId: 'host-id',
              nativeLanguage: 'fr',
              participants: const [],
              gifApiKey: 'test-key',
              replyTo: original,
              onClearReply: () => cleared++,
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('room-comment-tools')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a GIF'));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('room-gif-search'));
      expect(field, findsOneWidget);
      Navigator.of(tester.element(field)).pop(gif);
      await tester.pumpAndSettle();

      expect(posted, {
        'type': 'GIF',
        'content': gif.url,
        'replyTo': original.id,
        'width': 320,
        'height': 200,
      });
      expect(voice.draft, 'A draft worth keeping');
      expect(cleared, success ? 1 : 0);
      expect(voice.draftReplyTo, success ? null : original);
    });
  }
}
