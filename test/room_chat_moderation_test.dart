import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/language_correction_card.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comments.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/live_room_screen.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);
  @override
  bool get connected => true;

  void replace(JoinedRoom room) {
    joined = room;
    notifyListeners();
  }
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
  List<Map<String, dynamic>> reactions = const [],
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
      'reactions': reactions,
    },
    'engagement': {},
  },
};

void main() {
  testWidgets('a stale comment menu cannot pin after host permissions change', (
    tester,
  ) async {
    final writes = <http.Request>[];
    final comments = <Map<String, dynamic>>[
      {
        'id': 'comment',
        'authorId': 'bob',
        'type': 'TEXT',
        'content': 'Good morning',
      },
    ];
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: MockClient((request) async {
        writes.add(request);
        return http.Response('', 204);
      }),
      accessToken: () async => 'token',
    );
    addTearDown(api.client.close);
    final voice = _ConnectedVoice(RoomApi(api))
      ..roomId = 'room'
      ..fresh = true
      ..joined = JoinedRoom.fromJson(
        _snapshot(comments: comments, mutedUsers: []),
      );
    addTearDown(voice.dispose);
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
    await tester.longPress(
      find.textContaining('Good morning', findRichText: true),
    );
    await tester.pumpAndSettle();
    final pin = find.text('Pin comment');
    expect(pin, findsOneWidget);
    voice.replace(
      JoinedRoom.fromJson(
        _snapshot(role: 'LISTENER', comments: comments, mutedUsers: []),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    expect(voice.joined!.messages.single.pinned, isFalse);
    expect(
      find.text('This action is no longer available. Check the current room.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('room correction preserves the original and a failed draft', (
    tester,
  ) async {
    final writes = <http.Request>[];
    var fail = true;
    var hasCorrection = false;
    var status = 'PENDING';
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          accessToken: () async => 'token',
          client: MockClient((request) async {
            if (request.method == 'GET') {
              return http.Response(
                jsonEncode(
                  _snapshot(
                    comments: [
                      {
                        'id': 'original',
                        'authorId': 'bob',
                        'type': 'TEXT',
                        'content': 'I am agree with you.',
                      },
                      if (hasCorrection)
                        {
                          'id': 'suggestion',
                          'authorId': 'host',
                          'type': 'CORRECTION',
                          'content': 'I am agree with you.',
                          'correctedContent': 'I agree with you.',
                          'tip': 'Agree is already a verb.',
                          'replyTo': 'original',
                          'correctionStatus': status,
                          'correctionForAuthorId': 'bob',
                        },
                    ],
                    mutedUsers: [],
                  ),
                ),
                200,
              );
            }
            writes.add(request);
            if (request.url.path.endsWith('correction-resolution')) {
              status = 'ACCEPTED';
            } else if (fail) {
              return http.Response('{}', 500);
            } else {
              hasCorrection = true;
            }
            return http.Response('', 204);
          }),
        ),
      ),
    )..roomId = 'room';
    addTearDown(voice.dispose);
    await voice.refresh();

    Future<void> show(String myId) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: voice,
            builder: (_, _) => SingleChildScrollView(
              child: LiveConversation(
                voice: voice,
                room: voice.joined!,
                myId: myId,
              ),
            ),
          ),
        ),
      ),
    );

    await show('host');
    await tester.longPress(
      find.textContaining('I am agree with you.', findRichText: true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suggest a correction'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('room-correction-text'));
    final tip = find.byKey(const ValueKey('room-correction-tip'));
    final send = find.widgetWithText(FilledButton, 'Send correction');
    expect(
      tester.widget<TextField>(field).controller!.text,
      'I am agree with you.',
    );
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.enterText(field, 'I agree with you.');
    expect(tip, findsNothing);
    await tester.tap(find.byKey(const ValueKey('room-correction-add-tip')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(tip).focusNode!.hasFocus, isTrue);
    await tester.enterText(tip, 'Agree is already a verb.');
    await tester.pumpAndSettle();
    expect(find.byType(LanguageCorrectionCard), findsOneWidget);
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller!.text,
      'I agree with you.',
    );
    expect(
      tester.widget<TextField>(tip).controller!.text,
      'Agree is already a verb.',
    );
    expect(find.textContaining('Try again'), findsOneWidget);
    final payload = {
      'type': 'CORRECTION',
      'content': 'I am agree with you.',
      'correctedContent': 'I agree with you.',
      'tip': 'Agree is already a verb.',
      'replyTo': 'original',
    };
    expect(jsonDecode(writes.single.body), payload);

    fail = false;
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(field, findsNothing);
    expect(jsonDecode(writes.last.body), payload);
    expect(voice.joined!.messages.first.content, 'I am agree with you.');
    final card = find.byType(LanguageCorrectionCard);
    expect(
      tester.widget<LanguageCorrectionCard>(card).tip,
      'Agree is already a verb.',
    );
    expect(find.text('Accept correction'), findsNothing);
    expect(find.text('Waiting for the learner'), findsOneWidget);

    await show('bob');
    await tester.pumpAndSettle();
    final accept = find.text('Accept correction');
    await tester.ensureVisible(accept);
    await tester.tap(accept);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(
      writes.last.url.path,
      endsWith('/comments/suggestion/correction-resolution'),
    );
    expect(
      tester.widget<LanguageCorrectionCard>(card).status,
      CorrectionStatus.accepted,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('room comment reaction waits for the server snapshot', (
    tester,
  ) async {
    final writes = <http.Request>[];
    final confirmation = Completer<http.Response>();
    var mine = false;
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          accessToken: () async => 'token',
          client: MockClient((request) async {
            if (request.method == 'GET') {
              return http.Response(
                jsonEncode(
                  _snapshot(
                    comments: [
                      {
                        'id': 'comment',
                        'authorId': 'bob',
                        'type': 'TEXT',
                        'content': 'Good morning',
                      },
                    ],
                    mutedUsers: [],
                    reactions: [
                      {
                        'commentId': 'comment',
                        'counts': {'CLAP': mine ? 2 : 1},
                        'mine': mine ? 'CLAP' : null,
                      },
                    ],
                  ),
                ),
                200,
              );
            }
            writes.add(request);
            return confirmation.future;
          }),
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
            builder: (_, _) => SingleChildScrollView(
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
    final chip = find.byType(SadaReactionChip);
    expect(tester.widget<SadaReactionChip>(chip).selected, isFalse);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(writes.single.method, 'PUT');
    expect(jsonDecode(writes.single.body), {'reaction': 'CLAP'});
    expect(tester.widget<SadaReactionChip>(chip).selected, isFalse);

    mine = true;
    confirmation.complete(http.Response('', 204));
    await tester.pumpAndSettle();
    expect(tester.widget<SadaReactionChip>(chip).selected, isTrue);
    expect(tester.widget<SadaReactionChip>(chip).count, 2);
    expect(tester.takeException(), isNull);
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

    await tester.longPress(
      find.textContaining('Good morning', findRichText: true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin comment'));
    await tester.pumpAndSettle();
    expect(voice.joined!.messages.single.pinned, isTrue);

    await tester.longPress(
      find.textContaining('Good morning', findRichText: true),
    );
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
    await tester.tap(find.text('Muted people'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow comments'));
    await tester.pumpAndSettle();
    expect(voice.joined!.mutedCommenters, isEmpty);

    await tester.longPress(
      find.textContaining('Good morning', findRichText: true),
    );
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

    await tester.longPress(
      find.textContaining('Good morning', findRichText: true),
    );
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
    await tester.longPress(
      find.textContaining('Good morning', findRichText: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete comment'), findsNothing);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Pin comment'), findsOneWidget);
  });

  testWidgets(
    'reply quotes reveal offscreen originals in place without fetching history',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response('', 404);
      });
      addTearDown(client.close);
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

      final original = <String, dynamic>{
        'id': 'old',
        'authorId': 'bob',
        'type': 'TEXT',
        'content': 'Old context',
      };
      final reply = <String, dynamic>{
        'id': 'reply',
        'authorId': 'host',
        'type': 'TEXT',
        'content': 'Newest reply',
        'replyTo': 'old',
      };
      JoinedRoom joined(List<Map<String, dynamic>> comments) =>
          JoinedRoom.fromJson(
            _snapshot(comments: comments, mutedUsers: const []),
          );
      voice.replace(
        joined([
          original,
          for (var n = 0; n < 24; n++)
            {
              ...original,
              'id': 'middle-$n',
              'content': 'Intermediate comment $n',
            },
          reply,
        ]),
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: const TextScaler.linear(1.8),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: voice,
              builder: (_, _) => RoomComments(
                voice: voice,
                room: voice.joined!,
                myId: 'host',
                nativeLanguage: 'en',
                expanded: true,
              ),
            ),
          ),
        ),
      );
      final quote = find.byKey(const ValueKey('room-open-original-reply'));
      final highlighted = find.byKey(const ValueKey('room-original-highlight'));
      final feed = find.byKey(const PageStorageKey('room-comments-room'));
      final quotedText = find.descendant(
        of: quote,
        matching: find.text('Old context'),
      );
      expect(quotedText.hitTestable(), findsOneWidget);
      expect(find.byTooltip('Jump to original comment'), findsOneWidget);
      expect(find.text('Replying to: Old context'), findsNothing);
      expect(find.text('Old context').hitTestable(), findsOneWidget);
      expect(tester.getSize(quote).height, greaterThanOrEqualTo(48));
      await tester.tap(quote);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find
            .descendant(
              of: highlighted,
              matching: find.textContaining('Old context', findRichText: true),
            )
            .hitTestable(),
        findsOneWidget,
      );
      expect(highlighted.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(feed).overlaps(tester.getRect(highlighted)),
        isTrue,
      );
      await tester.pump(const Duration(seconds: 2));
      expect(highlighted, findsNothing);

      voice.replace(joined([reply]));
      await tester.pumpAndSettle();
      expect(find.text('Original comment unavailable'), findsOneWidget);
      expect(quote, findsNothing);

      const imageUrl = 'https://static.klipy.com/example.gif';
      voice.replace(
        joined([
          {...original, 'type': 'GIF', 'content': imageUrl},
          reply,
        ]),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: quote, matching: find.text('GIF')),
        findsOneWidget,
      );
      expect(find.textContaining(imageUrl), findsNothing);
      await tester.ensureVisible(quote);
      await tester.pumpAndSettle();
      await tester.tap(quote);
      await tester.pumpAndSettle();
      expect(highlighted.hitTestable(), findsOneWidget);

      voice.roomId = 'different-room';
      voice.replace(joined([reply]));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(requests, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pinned spotlight reveals the original comment without a fetch', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => throw StateError('Unexpected fetch'),
    );
    addTearDown(client.close);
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
    voice.replace(
      JoinedRoom.fromJson(
        _snapshot(
          mutedUsers: const [],
          comments: [
            {
              'id': 'pinned',
              'authorId': 'bob',
              'type': 'TEXT',
              'content': 'Phrase of the day',
              'pinnedAt': '2026-12-21T00:00:00Z',
            },
            for (var index = 0; index < 30; index++)
              {
                'id': 'message-$index',
                'authorId': 'bob',
                'type': 'TEXT',
                'content': 'Message $index',
              },
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RoomComments(
            voice: voice,
            room: voice.joined!,
            myId: 'host',
            nativeLanguage: 'en',
            expanded: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final spotlight = find.byKey(const ValueKey('room-pinned-spotlight'));
    expect(spotlight.hitTestable(), findsOneWidget);
    expect(tester.getSize(spotlight).height, greaterThanOrEqualTo(48));
    await tester.tap(spotlight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final highlighted = find.byKey(const ValueKey('room-original-highlight'));
    expect(highlighted, findsOneWidget);
    final feed = find.byKey(const PageStorageKey('room-comments-room'));
    expect(tester.getRect(feed).overlaps(tester.getRect(highlighted)), isTrue);
    expect(
      find
          .descendant(
            of: highlighted,
            matching: find.textContaining(
              'Phrase of the day',
              findRichText: true,
            ),
          )
          .hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('comment reply swipe follows LTR and RTL direction', (
    tester,
  ) async {
    final snapshot = jsonEncode(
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
    );

    for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
      final voice =
          _ConnectedVoice(
              RoomApi(
                ApiClient(
                  origin: Uri.https('rooms.test'),
                  client: MockClient((_) async => http.Response(snapshot, 200)),
                  accessToken: () async => 'token',
                ),
              ),
            )
            ..roomId = 'room'
            ..fresh = true;
      addTearDown(voice.dispose);
      await voice.refresh();
      final replies = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: LiveConversation(
                voice: voice,
                room: voice.joined!,
                myId: 'host',
                onReplySelected: (message) => replies.add(message.id),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final comment = find.textContaining('Good morning', findRichText: true);
      final center = tester.getCenter(comment);
      final positiveDirection = direction == TextDirection.ltr ? 1.0 : -1.0;
      await tester.dragFrom(center, Offset(positiveDirection * 30, 0));
      await tester.pumpAndSettle();
      expect(replies, isEmpty);

      final width = tester.getSize(find.byType(Scaffold)).width;
      final edgeStart = Offset(
        direction == TextDirection.ltr ? 10 : width - 10,
        center.dy,
      );
      await tester.dragFrom(edgeStart, Offset(positiveDirection * 76, 0));
      await tester.pumpAndSettle();
      expect(replies, isEmpty);

      await tester.dragFrom(center, Offset(positiveDirection * 76, 0));
      await tester.pumpAndSettle();
      expect(replies, ['comment']);
    }
  });

  testWidgets('comment actions remain reachable with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final voice =
        _ConnectedVoice(
            RoomApi(
              ApiClient(
                origin: Uri.https('rooms.test'),
                client: MockClient(
                  (_) async => http.Response(
                    jsonEncode(
                      _snapshot(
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.8)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: LiveConversation(
              voice: voice,
              room: voice.joined!,
              myId: 'host',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final semantics = tester.ensureSemantics();
    final commentNode = find.bySemanticsLabel('Bob. Good morning');
    expect(commentNode, findsOneWidget);
    RendererBinding.instance.renderViews.first.owner!.semanticsOwner!
        .performAction(
          tester.getSemantics(commentNode).id,
          SemanticsAction.customAction,
          CustomSemanticsAction.getIdentifier(
            CustomSemanticsAction(label: 'Comment actions'),
          ),
        );
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    final deleteAction = find.text('Delete comment');
    expect(deleteAction, findsOneWidget);
    await tester.ensureVisible(deleteAction);
    await tester.pumpAndSettle();
    expect(tester.getRect(deleteAction).bottom, lessThanOrEqualTo(400));
    expect(tester.takeException(), isNull);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(Scaffold))).pop();
    await tester.pumpAndSettle();
    final actions = find.byKey(const ValueKey('room-comment-actions-comment'));
    await tester.ensureVisible(actions);
    await tester.tap(actions);
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    Navigator.of(tester.element(find.byType(Scaffold))).pop();
    await tester.pumpAndSettle();
    final author = find.byKey(const ValueKey('comment-author-avatar-comment'));
    await tester.ensureVisible(author);
    await tester.tap(author);
    await tester.pumpAndSettle();
    expect(find.byType(RoomParticipantQuickSheet), findsOneWidget);
    semantics.dispose();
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

    final composer = find.byKey(const ValueKey('room-comment-composer-room'));
    expect(composer, findsOneWidget);
    expect(tester.getRect(composer).bottom, lessThan(544));

    final semantics = tester.ensureSemantics();
    final roomTitleSemantics = tester.getSemantics(find.text('Practice'));
    expect(roomTitleSemantics.label, 'Practice');
    expect(roomTitleSemantics.flagsCollection.isLiveRegion, isFalse);
    final connectionSemantics = tester.getSemantics(
      find.byKey(const ValueKey('room-header-connection-announcement')),
    );
    expect(connectionSemantics.label, 'Connected');
    expect(connectionSemantics.flagsCollection.isLiveRegion, isTrue);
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
    await tester.longPress(find.text('Existing room comment 11'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear reply'), findsOneWidget);
    expect(tester.widget<TextField>(composer).controller!.text, draft);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    await tester.tap(find.byTooltip('Clear reply'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(composer).controller!.text, draft);
    final sendButton = find.byKey(const ValueKey('room-send-comment'));
    expect(tester.widget<IconButton>(sendButton).onPressed, isNotNull);
    await tester.tap(sendButton);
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
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('live-room-expanded-content')),
      findsOneWidget,
    );
    expect(voice.roomId, 'room');
    expect(voice.connected, isTrue);
    expect(tester.widget<TextField>(composer).controller!.text, draft);

    await tester.tap(sendButton);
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
