import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_open_button.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_audio_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/live_dm_thread_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/dm_message_context_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/live_dm_inbox_screen.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/features/chats/data/dm_api.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

const _conversation = {
  'id': 'chat',
  'peerId': 'peer',
  'state': 'ACTIVE',
  'incomingRequest': false,
  'lastMessageAt': '2026-12-18T00:00:00Z',
  'muted': false,
  'archived': false,
  'unreadCount': 1,
};

Map<String, Object?> _message(
  String id, {
  String body = 'Hello',
  String sender = 'peer',
  String client = 'client',
}) => {
  'id': id,
  'conversationId': 'chat',
  'senderId': sender,
  'clientMsgId': client,
  'kind': 'TEXT',
  'body': body,
  'createdAt': '2026-12-18T00:00:00Z',
  'deleted': false,
  'reactions': [],
};

http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json'},
);

ApiClient _api(MockClient client) => ApiClient(
  origin: Uri.https('service.test'),
  client: client,
  accessToken: () async => 'token',
);

class _PinSession extends AccountSession {
  @override
  Future<String?> build() async => 'account-a';

  void switchAccount(String account) => state = AsyncData(account);
}

class _Member extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('me', 'Me', 'me', 'en', ['fr'], '', null);
}

class _JoinedVoice extends LiveVoice {
  _JoinedVoice(super.api) {
    roomId = 'room-one';
    fresh = true;
  }

  @override
  bool get connected => roomId != null;

  void switchTo(String room) {
    roomId = room;
    notifyListeners();
  }
}

Widget _app(
  ApiClient api,
  Widget screen, {
  Locale locale = const Locale('en'),
  double scale = 1,
  bool reduceMotion = false,
  LiveVoice? voice,
  _PinSession? session,
}) => ProviderScope(
  overrides: [
    if (session != null) sessionProvider.overrideWith(() => session),
    userClientProvider.overrideWithValue(api),
    roomClientProvider.overrideWithValue(api),
    if (voice != null) liveVoiceProvider.overrideWithValue(voice),
    memberProfileProvider.overrideWith(_Member.new),
    inboxEventsProvider.overrideWith((_) => const Stream.empty()),
  ],
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData.dark(useMaterial3: true),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduceMotion,
      ),
      child: child!,
    ),
    home: screen,
  ),
);

void main() {
  testWidgets(
    'inbox pins persist by account and keep service order inside groups',
    (tester) async {
      const channel = MethodChannel('sadafm/dm_pins');
      final storage = <String, Set<String>>{};
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'read') {
          return storage[call.arguments]?.toList() ?? <String>[];
        }
        expect(call.method, 'set');
        final data = call.arguments as Map;
        final ids = storage.putIfAbsent(data['account'] as String, () => {});
        if (data['pinned'] == true) {
          ids.add(data['conversation'] as String);
        } else {
          ids.remove(data['conversation']);
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      var requests = 0;
      final client = MockClient((req) async {
        requests++;
        if (req.url.path.endsWith('/users/batch')) {
          return _json([
            {'id': 'peer', 'displayName': 'First'},
            {'id': 'second', 'displayName': 'Second'},
            {'id': 'third', 'displayName': 'Third'},
            {'id': 'request', 'displayName': 'Request'},
          ]);
        }
        if (req.url.path.endsWith('/conversations')) {
          return _json({
            'items': [
              _conversation,
              {..._conversation, 'id': 'chat-2', 'peerId': 'second'},
              {..._conversation, 'id': 'chat-3', 'peerId': 'third'},
              {
                ..._conversation,
                'id': 'chat-4',
                'peerId': 'request',
                'incomingRequest': true,
                'state': 'PENDING_REQUEST',
              },
            ],
            'hasMore': false,
          });
        }
        fail('Unexpected route ${req.url}');
      });
      addTearDown(client.close);
      var session = _PinSession();
      Future<void> pumpInbox() async {
        await tester.pumpWidget(
          _app(_api(client), const LiveDmInboxScreen(), session: session),
        );
        await tester.pumpAndSettle();
      }

      Finder row(String id) => find.byKey(ValueKey('dm-inbox-$id'));
      Future<void> menu(String id) async {
        await tester.tap(
          find.descendant(
            of: row(id),
            matching: find.byTooltip('More actions'),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> pin(String id, String label) async {
        await menu(id);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      double position(String id) => tester.getTopLeft(row(id)).dy;
      await pumpInbox();
      final initialRequests = requests;
      expect(position('chat'), lessThan(position('chat-2')));
      await tester.longPress(
        find.descendant(of: row('chat-3'), matching: find.text('Third')),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(MenuItemButton, 'Pin chat'), findsOneWidget);
      expect(requests, initialRequests);
      await tester.tap(find.widgetWithText(MenuItemButton, 'Pin chat'));
      await tester.pumpAndSettle();
      expect(position('chat-3'), lessThan(position('chat')));
      await pin('chat-2', 'Pin chat');
      expect(position('chat-2'), lessThan(position('chat-3')));
      expect(position('chat-3'), lessThan(position('chat')));
      expect(storage['account-a'], {'chat-2', 'chat-3'});
      expect(requests, initialRequests);
      await menu('chat-4');
      expect(find.text('Pin chat'), findsNothing);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      session.switchAccount('account-b');
      await tester.pumpAndSettle();
      expect(position('chat'), lessThan(position('chat-2')));
      expect(find.byIcon(Icons.push_pin), findsNothing);
      session.switchAccount('account-a');
      await tester.pumpAndSettle();
      expect(position('chat-2'), lessThan(position('chat')));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      session = _PinSession();
      await pumpInbox();
      expect(position('chat-2'), lessThan(position('chat')));
      await pin('chat-2', 'Unpin chat');
      expect(position('chat-3'), lessThan(position('chat')));
      expect(position('chat'), lessThan(position('chat-2')));
      expect(storage['account-a'], {'chat-3'});
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'private read is never upgraded and only eligible active reads can share',
    () async {
      final payloads = <Map>[];
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/dm/conversations/chat/read');
        payloads.add(jsonDecode(request.body) as Map);
        return http.Response('', 204);
      });
      addTearDown(client.close);

      DmThread thread({bool active = true, bool ownNewest = false}) {
        final t = DmThread(DmApi(_api(client)), 'chat', onInboxChanged: () {})
          ..conversation = DmConversation.fromJson({
            ..._conversation,
            'state': active ? 'ACTIVE' : 'PENDING_REQUEST',
          })
          ..messages = [
            if (ownNewest) DmMessage.fromJson(_message('own', sender: 'me')),
            DmMessage.fromJson(_message('target')),
          ];
        addTearDown(t.dispose);
        return t;
      }

      final private = thread();
      await private.markRead('target', shareIfEligible: true);
      private.setReceiptSharing(true);
      await private.markRead('target', shareIfEligible: true);
      await (thread()..setReceiptSharing(true)).markRead('target');
      await (thread(
        active: false,
      )..setReceiptSharing(true)).markRead('target', shareIfEligible: true);
      await (thread(
        ownNewest: true,
      )..setReceiptSharing(true)).markRead('target', shareIfEligible: true);
      await (thread()..setReceiptSharing(true)).markRead(
        'target',
        shareIfEligible: true,
      );

      expect(payloads.map((payload) => payload['shareReceipt']), [
        false,
        false,
        false,
        false,
        true,
      ]);
    },
  );

  test(
    'seen only follows the peer’s receipt for a loaded outgoing message',
    () {
      final t =
          DmThread(
              DmApi(
                _api(
                  MockClient(
                    (_) async => throw StateError('Unexpected network call'),
                  ),
                ),
              ),
              'chat',
              onInboxChanged: () {},
            )
            ..conversation = DmConversation.fromJson(_conversation)
            ..messages = [
              DmMessage.fromJson(_message('own-new', sender: 'me')),
              DmMessage.fromJson(_message('own-old', sender: 'me')),
              DmMessage.fromJson(_message('incoming')),
            ];
      addTearDown(t.dispose);
      void receipt(String actor, String message) => t.receivePeerReceipt(
        actor: actor,
        messageId: message,
        viewerId: 'me',
      );

      receipt('peer', 'own-new');
      expect(t.peerSeenMessageId, isNull);
      t.setReceiptSharing(true);
      receipt('someone-else', 'own-new');
      receipt('peer', 'missing');
      receipt('peer', 'incoming');
      expect(t.peerSeenMessageId, isNull);
      receipt('peer', 'own-new');
      receipt('peer', 'own-old');
      expect(t.peerSeenMessageId, 'own-new');
      t.setReceiptSharing(false);
      t.setReceiptSharing(true);
      expect(t.peerSeenMessageId, isNull);
    },
  );

  TestWidgetsFlutterBinding.ensureInitialized();

  test('voice grants authenticate to the service but not the signed storage URL; retry retains the media key', () async {
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    final key = 'dm-voice/chat/me/voice.m4a';
    final expiry = DateTime.now()
        .add(const Duration(minutes: 5))
        .toUtc()
        .toIso8601String();
    var grants = 0, uploads = 0, sends = 0, plays = 0;
    final service = MockClient((req) async {
      expect(req.headers['authorization'], 'Bearer token');
      switch (req.url.path) {
        case '/api/v1/dm/conversations/chat/voice-notes/upload-url':
          grants++;
          expect(req.method, 'POST');
          expect(jsonDecode(req.body), {
            'contentType': 'audio/mp4',
            'sizeBytes': 4,
            'durationMs': 2000,
          });
          return _json({
            'conversationId': 'chat',
            'mediaObjectKey': key,
            'uploadUrl': 'https://storage.test/upload?signature=test',
            'expiresAt': expiry,
          });
        case '/api/v1/dm/conversations/chat/messages':
          sends++;
          final body = jsonDecode(req.body);
          expect(body, {
            'clientMsgId': 'retry-id',
            'kind': 'VOICE_NOTE',
            'mediaObjectKey': key,
            'voiceDurationMs': 2000,
            'voiceCodec': 'aac',
            'replyToMessageId': 'older',
          });
          if (sends == 1) return http.Response('', 503);
          return _json({
            ..._message('voice', client: 'retry-id'),
            'kind': 'VOICE_NOTE',
            'hasVoiceNote': true,
            'voiceDurationMs': 2000,
          }, 201);
        case '/api/v1/dm/messages/voice/media-url':
          expect(req.method, 'GET');
          return _json({
            'messageId': 'voice',
            'playbackUrl': 'https://storage.test/play?signature=test',
            'expiresAt': expiry,
          });
        default:
          fail('Unexpected service call: ${req.url.path}');
      }
    });
    addTearDown(service.close);
    final api = DmApi(
      _api(service),
      mediaClient: () => MockClient((req) async {
        expect(req.headers['authorization'], isNull);
        expect(req.headers['dpop'], isNull);
        expect(req.followRedirects, isFalse);
        if (req.method == 'PUT') {
          uploads++;
          expect(req.headers['content-type'], 'audio/mp4');
          expect(req.bodyBytes, bytes);
          return http.Response('', 200);
        }
        plays++;
        return http.Response.bytes(bytes, 200);
      }),
    );
    final draft = DmDraft(
      clientMsgId: 'retry-id',
      kind: 'VOICE_NOTE',
      replyTo: 'older',
      voiceNote: DmVoiceNote(bytes, 2000),
    );
    final prepared = await api.uploadVoice('chat', draft);
    expect(prepared.voiceNote, isNull);
    expect(prepared.mediaObjectKey, key);
    expect(prepared.clientMsgId, 'retry-id');
    await expectLater(api.send('chat', prepared), throwsA(isA<ApiFailure>()));
    final retried = await api.uploadVoice('chat', prepared.freeze());
    final message = await api.send('chat', retried);
    expect(message.hasVoiceNote, isTrue);
    expect(message.voiceDurationMs, 2000);
    expect(await api.voicePlayback('voice'), bytes);
    expect([grants, uploads, sends, plays], [1, 1, 2, 1]);
  });

  test(
    'voice input bounds and wrong/expired grants fail before media transport',
    () async {
      expect(() => DmVoiceNote(Uint8List(0), 100), throwsFormatException);
      expect(
        () => DmVoiceNote(Uint8List(1), DmVoiceNote.maxDurationMs + 1),
        throwsFormatException,
      );
      final service = MockClient(
        (req) async => _json({
          'messageId': 'different',
          'playbackUrl': 'https://storage.test/audio',
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 1))
              .toIso8601String(),
        }),
      );
      addTearDown(service.close);
      final api = DmApi(
        _api(service),
        mediaClient: () => throw StateError('Unexpected storage request'),
      );
      await expectLater(api.voicePlayback('voice'), throwsFormatException);
    },
  );

  test('native voice controller discards interrupted capture and never starts a cancelled download', () async {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
    const channel = MethodChannel('sadafm/voice_notes');
    const permissions = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(permissions, (call) async {
      expect(call.method, 'requestPermissions');
      return {Permission.microphone.value: 1};
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'stopRecording') {
        return {
          'bytes': Uint8List.fromList([1, 2, 3]),
          'durationMs': 1000,
        };
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(permissions, null);
    });
    var permitted = true;
    final audio = DmAudioController(permitted: () => permitted);
    addTearDown(audio.dispose);
    expect(await audio.startRecording(), isTrue);
    final note = await audio.stopRecording();
    expect(note?.durationMs, 1000);
    final download = Completer<Uint8List>();
    final playing = audio.play('voice', () => download.future);
    expect(audio.loadingPlayback, isTrue);
    audio.cancel();
    download.complete(Uint8List.fromList([1, 2, 3]));
    await playing;
    expect(calls, ['startRecording', 'stopRecording', 'stopPlayback']);
    expect(audio.playingId, isNull);
    expect(await audio.startRecording(), isTrue);
    audio.cancel();
    expect(audio.recording, isFalse);
    permitted = false;
    expect(await audio.startRecording(), isFalse);
    expect(calls.last, 'cancelRecording');
  });

  test('message context uses its authenticated route and rejects an unrelated conversation', () async {
    var wrongConversation = false;
    final client = MockClient((req) async {
      expect(req.method, 'GET');
      expect(
        req.url.path,
        '/api/v1/dm/conversations/chat/messages/anchor/context',
      );
      expect(req.url.queryParameters, {'limitPerSide': '15'});
      expect(req.headers['authorization'], 'Bearer token');
      return _json({
        'anchorMessageId': 'anchor',
        'items': [
          _message('older'),
          {
            ..._message('anchor'),
            if (wrongConversation) 'conversationId': 'different',
          },
          _message('newer'),
        ],
        'hasOlder': true,
        'hasNewer': true,
      });
    });
    addTearDown(client.close);
    final api = DmApi(_api(client));
    final window = await api.messageContext('chat', 'anchor');
    expect(window.items.map((message) => message.id), [
      'older',
      'anchor',
      'newer',
    ]);
    expect(window.anchorId, 'anchor');
    expect(window.hasOlder && window.hasNewer, isTrue);
    wrongConversation = true;
    await expectLater(
      api.messageContext('chat', 'anchor'),
      throwsFormatException,
    );
  });

  testWidgets(
    'historical context renders selected message without issuing read or mutation requests',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var calls = 0;
      final client = MockClient((req) async {
        calls++;
        expect(req.method, 'GET');
        expect(
          req.url.path,
          '/api/v1/dm/conversations/chat/messages/anchor/context',
        );
        return _json({
          'anchorMessageId': 'anchor',
          'items': [
            _message('older'),
            _message('anchor', body: 'مرحبا'),
            _message('newer'),
          ],
          'hasOlder': true,
          'hasNewer': true,
        });
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        _app(
          _api(client),
          const DmMessageContextScreen(
            conversationId: 'chat',
            messageId: 'anchor',
          ),
          locale: const Locale('ar'),
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('مرحبا'), findsOneWidget);
      expect(find.text('الرسالة المحددة'), findsOneWidget);
      expect(find.byKey(const ValueKey('dm-actions-anchor')), findsNothing);
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Say hi drafts a real language starter and confirms only a sent request',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final writes = <Map<String, Object?>>[];
      final sendResponse = Completer<http.Response>();
      final opens = <String>[];
      Map<String, Object?>? sent;
      final pending = {
        ..._conversation,
        'state': 'PENDING_REQUEST',
        'unreadCount': 0,
      };
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/users/batch')) {
          return _json([
            {'id': 'peer', 'displayName': 'Camille'},
          ]);
        }
        if (path.endsWith('/conversations/peer') && request.method == 'POST') {
          opens.add(path);
          return _json(pending);
        }
        if (path.endsWith('/conversations/chat')) {
          return _json({
            ...pending,
            if (sent != null) 'lastMessageKind': 'TEXT',
          });
        }
        if (path.endsWith('/messages') && request.method == 'GET') {
          return _json({
            'items': [?sent],
            'hasMore': false,
            'sequence': sent == null ? 0 : 1,
          });
        }
        if (path.endsWith('/changes')) {
          return _json({
            'items': [],
            'updates': [?sent],
            'nextSequence': sent == null ? 0 : 1,
            'hasMore': false,
            'resetRequired': false,
          });
        }
        if (path.endsWith('/messages') && request.method == 'POST') {
          writes.add(jsonDecode(request.body) as Map<String, Object?>);
          return sendResponse.future;
        }
        fail('Unexpected route ${request.url}');
      });
      final voice = _JoinedVoice(RoomApi(_api(client)));
      final router = GoRouter(
        initialLocation: '/people',
        routes: [
          GoRoute(
            path: '/people',
            builder: (context, _) => Scaffold(
              body: Center(
                child: DmOpenButton(
                  peerId: 'peer',
                  peerName: 'Camille',
                  offerGreeting: true,
                  peerSpokenLanguages: const ['fr'],
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/chat/:id',
            builder: (context, state) => LiveDmThreadScreen(
              state.pathParameters['id']!,
              greeting: state.extra as DmGreetingEntry?,
            ),
          ),
        ],
      );
      addTearDown(client.close);
      addTearDown(voice.dispose);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(_api(client), Router.withConfig(config: router), voice: voice),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Say hi'));
      await tester.pumpAndSettle();
      final composer = find.byKey(const ValueKey('dm-composer'));
      final send = find.byKey(const ValueKey('dm-send'));
      final start = find.byKey(const ValueKey('dm-starter-0'));
      expect(find.text('Say hi to Camille'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dm-greeting-entry-motion')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.translate), findsOneWidget);
      expect(find.byIcon(Icons.mail_outline), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.widget<TextField>(composer).controller!.text, isEmpty);
      expect(
        find.text('Your first message will be a request.'),
        findsOneWidget,
      );
      expect(find.textContaining('Request sent'), findsNothing);
      expect(find.byTooltip('Send request'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.descendant(of: send, matching: find.byType(IconButton)),
            )
            .onPressed,
        isNull,
      );
      expect(opens, hasLength(1));
      expect(writes, isEmpty);

      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(composer).controller!.text,
        'Hi! I’m practising French. Want to chat?',
      );
      expect(tester.testTextInput.isVisible, isTrue);
      expect(writes, isEmpty);
      await tester.enterText(composer, 'Bonjour Camille!');
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Message'), findsOneWidget);
      expect(voice.roomId, 'room-one');
      await tester.tap(find.text('Message'));
      await tester.pumpAndSettle();
      expect(find.text('Say hi to Camille'), findsNothing);
      expect(
        tester.widget<TextField>(composer).controller!.text,
        'Bonjour Camille!',
      );
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(send);
      await tester.pump();
      expect(writes.single['body'], 'Bonjour Camille!');
      expect(find.textContaining('Request sent'), findsNothing);
      sent = _message(
        'server-message',
        body: 'Bonjour Camille!',
        sender: 'me',
        client: writes.single['clientMsgId'] as String,
      );
      sendResponse.complete(_json(sent, 201));
      await tester.pumpAndSettle();
      expect(
        find.text('Request sent. They can accept when ready.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Send request'), findsNothing);
      expect(find.byIcon(Icons.mail_outline), findsNothing);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(tester.widget<TextField>(composer).controller!.text, isEmpty);
      expect(voice.roomId, 'room-one');
      final container = ProviderScope.containerOf(tester.element(composer));
      expect(container.read(dmThreadProvider('chat')).error, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final hasHistory in [false, true]) {
    testWidgets('Arabic Say hi handles request history: $hasHistory', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/users/batch')) {
          return _json([
            {'id': 'peer', 'displayName': 'هند'},
          ]);
        }
        if (path.endsWith('/conversations/chat')) {
          return _json({
            ..._conversation,
            'state': 'PENDING_REQUEST',
            'unreadCount': 0,
            if (hasHistory) 'lastMessageKind': 'TEXT',
          });
        }
        if (path.endsWith('/messages')) {
          // A server-owned previous-message summary must not be ignored just
          // because the current history page no longer exposes its contents.
          return _json({'items': [], 'hasMore': false, 'sequence': 0});
        }
        fail('Unexpected route ${request.url}');
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        _app(
          _api(client),
          LiveDmThreadScreen('chat', greeting: DmGreetingEntry('peer', ['ar'])),
          locale: const Locale('ar'),
          scale: 2,
          reduceMotion: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dm-greeting-entry-motion')),
        findsNothing,
      );
      final composer = find.byKey(const ValueKey('dm-composer'));
      final l = AppLocalizations.of(tester.element(composer))!;
      expect(
        find.text(l.peopleQuickHiTo('هند')),
        hasHistory ? findsNothing : findsOneWidget,
      );
      expect(
        find.text(l.dmGreetingFirstRequest),
        hasHistory ? findsNothing : findsOneWidget,
      );
      expect(
        find.text(l.dmGreetingRequestSent),
        hasHistory ? findsOneWidget : findsNothing,
      );
      expect(find.text(l.dmGreetingLanguageStarter('العربية')), findsNothing);
      if (!hasHistory) {
        final starter = find.byKey(const ValueKey('dm-starter-0'));
        await tester.ensureVisible(starter);
        await tester.pumpAndSettle();
        await tester.tap(starter);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        expect(
          tester.widget<TextField>(composer).controller!.text,
          l.dmGreetingGeneralStarter,
        );
        final send = find.byKey(const ValueKey('dm-send'));
        final dock = find.byKey(const ValueKey('dm-request-dock'));
        expect(find.descendant(of: dock, matching: send), findsOneWidget);
        expect(tester.getSize(send).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(composer).width, greaterThan(220));
        // Logical trailing is on the left in RTL; Send stays beside the draft.
        expect(
          tester.getRect(send).right,
          lessThan(tester.getRect(composer).left),
        );
        expect(
          tester.getRect(send).bottom,
          closeTo(tester.getRect(composer).bottom, 1),
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 230);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(send.hitTestable(), findsOneWidget);
        expect(tester.getRect(send).bottom, lessThanOrEqualTo(450));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets(
    'native DM inbox and request thread render at 320 dp Arabic RTL with enlarged text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/users/batch')) {
          return _json([
            {'id': 'peer', 'displayName': 'هند'},
          ]);
        }
        if (req.url.path.endsWith('/conversations')) {
          return _json({
            'items': [_conversation],
            'hasMore': false,
          });
        }
        if (req.url.path.endsWith('/conversations/chat')) {
          return _json({
            ..._conversation,
            'state': 'PENDING_REQUEST',
            'incomingRequest': true,
          });
        }
        if (req.url.path.endsWith('/messages')) {
          return _json({'items': [], 'hasMore': false, 'sequence': 0});
        }
        fail('Unexpected route ${req.url}');
      });
      addTearDown(client.close);
      final api = _api(client);
      await tester.pumpWidget(
        _app(
          api,
          const LiveDmInboxScreen(),
          locale: const Locale('ar'),
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('هند'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _app(
          api,
          const LiveDmThreadScreen('chat'),
          locale: const Locale('ar'),
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('هند'), findsOneWidget);
      expect(find.byKey(const ValueKey('dm-composer')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('swipe quotes a message without sending or clearing the draft', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var sends = 0;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/users/batch')) {
        return _json([
          {'id': 'peer', 'displayName': 'Camille'},
        ]);
      }
      if (path.endsWith('/conversations/chat')) {
        return _json({..._conversation, 'unreadCount': 0});
      }
      if (request.method == 'GET' && path.endsWith('/messages')) {
        return _json({
          'items': [_message('original', body: 'Original message')],
          'hasMore': false,
          'sequence': 1,
        });
      }
      if (path.endsWith('/typing')) return http.Response('', 204);
      if (request.method == 'POST' && path.endsWith('/messages')) {
        sends++;
        final body = jsonDecode(request.body) as Map<String, Object?>;
        expect(body['body'], 'Keep these words');
        expect(body['replyToMessageId'], 'original');
        return _json(
          _message(
            'reply',
            body: 'Keep these words',
            sender: 'me',
            client: body['clientMsgId'] as String,
          ),
          201,
        );
      }
      if (path.endsWith('/changes')) {
        return _json({
          'items': [],
          'updates': [],
          'hasMore': false,
          'resetRequired': false,
          'nextSequence': 1,
        });
      }
      fail('Unexpected route ${request.url}');
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      _app(_api(client), const LiveDmThreadScreen('chat')),
    );
    await tester.pumpAndSettle();
    final composer = find.byKey(const ValueKey('dm-composer'));
    await tester.enterText(composer, 'Keep these words');
    await tester.pumpAndSettle();
    await tester.drag(find.text('Original message'), const Offset(108, 0));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(composer),
      listen: false,
    );
    final draft = container.read(dmDraftsProvider)['chat']!;
    expect(draft.replyTo, 'original');
    expect(draft.text, 'Keep these words');
    expect(sends, 0);
    await tester.tap(find.byKey(const ValueKey('dm-send')));
    await tester.pumpAndSettle();
    expect(sends, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'thread header asks before inviting and verifies the active room',
    (tester) async {
      var invites = 0;
      final requests = <String>[];
      final client = MockClient((request) async {
        final endpoint = request.url.path;
        requests.add("${request.method} $endpoint");
        if (endpoint.endsWith('/users/batch')) {
          return _json([
            {'id': 'peer', 'displayName': 'Camille'},
          ]);
        }
        if (endpoint.endsWith('/conversations/chat')) {
          return _json({..._conversation, 'unreadCount': 0});
        }
        if (endpoint.endsWith('/messages')) {
          return _json({'items': [], 'hasMore': false, 'sequence': 1});
        }
        if (endpoint.endsWith('/room-one/chat-invites')) {
          invites++;
          final data = jsonDecode(request.body) as Map<String, Object?>;
          expect(data['conversationId'], 'chat');
          expect(data['targetUserId'], 'peer');
          expect(data['clientMessageId'], isNotEmpty);
          return http.Response('', 202);
        }
        if (endpoint.endsWith('/changes')) {
          return _json({
            'items': [],
            'updates': [],
            'hasMore': false,
            'resetRequired': false,
            'nextSequence': 1,
          });
        }
        fail('Unexpected route ${request.url}');
      });
      addTearDown(client.close);
      final api = _api(client);
      final voice = _JoinedVoice(RoomApi(api));
      addTearDown(voice.dispose);
      await tester.pumpWidget(
        _app(api, const LiveDmThreadScreen('chat'), voice: voice),
      );
      await tester.pumpAndSettle();
      final invite = find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(const ValueKey('dm-invite-room')),
      );
      expect(invite, findsOneWidget);
      await tester.tap(invite);
      await tester.pumpAndSettle();
      expect(invites, 0);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(invite);
      await tester.pumpAndSettle();
      voice.switchTo('changed-room');
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(invites, 0);
      voice.switchTo('room-one');
      await tester.pumpAndSettle();
      await tester.tap(invite);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 250));
      expect(invites, 1, reason: requests.join("; "));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'New chat uses loaded recent peers without searching or sending',
    (tester) async {
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/conversations') && req.method == 'GET') {
          return _json({
            'items': [_conversation],
            'hasMore': false,
          });
        }
        if (req.url.path.endsWith('/users/batch')) {
          return _json([
            {'id': 'peer', 'displayName': 'Camille', 'username': 'camille'},
          ]);
        }
        fail('Unexpected request ${req.method} ${req.url}');
      });
      addTearDown(client.close);
      await tester.pumpWidget(_app(_api(client), const LiveDmInboxScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);
      await tester.tap(find.byKey(const ValueKey('chat-compose-action')));
      await tester.pumpAndSettle();
      expect(find.text('Recent chats'), findsOneWidget);
      expect(find.text('@camille'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'recipient picker scrolls above a landscape keyboard at large text',
    (tester) async {
      tester.view.physicalSize = const Size(740, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      var searches = 0;
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/conversations')) {
          return _json({'items': [], 'hasMore': false});
        }
        if (req.url.path.endsWith('/users/search')) {
          searches++;
          expect(req.url.queryParameters['q'], 'هند');
          return _json([
            {'id': 'me', 'displayName': 'Self'},
            {'id': 'peer', 'displayName': 'هند'},
          ]);
        }
        fail('Unexpected route ${req.url}');
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        _app(
          _api(client),
          const LiveDmInboxScreen(),
          locale: const Locale('ar'),
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('chat-compose-action')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 185);
      await tester.pumpAndSettle();
      final input = find.byKey(const ValueKey('dm-recipient-search'));
      await tester.ensureVisible(input);
      await tester.enterText(input, 'هند');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(searches, 1);
      final result = find.text('هند').last;
      await tester.ensureVisible(result);
      await tester.pumpAndSettle();
      expect(find.text('Self'), findsNothing);
      expect(tester.getRect(result).bottom, lessThanOrEqualTo(205));
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'inbox paging, batch identities and unread count use authenticated routes',
    () async {
      final client = MockClient((req) async {
        expect(req.headers['authorization'], 'Bearer token');
        switch (req.url.path) {
          case '/api/v1/dm/conversations':
            expect(req.url.queryParameters, {
              'tab': 'REQUESTS',
              'size': '20',
              'cursor': 'next',
            });
            return _json({
              'items': [_conversation],
              'hasMore': true,
              'nextCursor': 'more',
            });
          case '/api/v1/users/batch':
            expect(jsonDecode(req.body), {
              'ids': ['peer'],
            });
            return _json([
              {'id': 'peer', 'displayName': 'Hana'},
            ]);
          case '/api/v1/dm/unread-count':
            return _json({'unreadConversations': 3});
          default:
            fail('Unexpected route ${req.url}');
        }
      });
      addTearDown(client.close);
      final api = DmApi(_api(client));
      final page = await api.inbox(DmInboxTab.requests, 'next');
      expect(page.nextCursor, 'more');
      expect(page.items.single.active, isTrue);
      expect((await api.peers(['peer', 'peer']))['peer']?.name, 'Hana');
      expect(await api.unread(), 3);
      final incoming = DmConversation.fromJson({
        ..._conversation,
        'state': 'PENDING_REQUEST',
        'incomingRequest': true,
      });
      expect(incoming.canCompose, isFalse);
      expect(
        DmConversation.fromJson({..._conversation, 'state': 'PENDING_REQUEST'})
            .canCompose,
        isTrue,
      );
    },
  );

  test('retry sends exactly the same client ID and payload; changes reconcile hidden and edited messages', () async {
    final payloads = <Object?>[];
    var denied = false;
    var changeCalls = 0;
    final client = MockClient((req) async {
      switch (req.url.path) {
        case '/api/v1/dm/conversations/chat':
          return denied ? http.Response('', 403) : _json(_conversation);
        case '/api/v1/users/batch':
          return _json([
            {'id': 'peer', 'displayName': 'Hana'},
          ]);
        case '/api/v1/dm/conversations/chat/messages':
          if (req.method == 'POST') {
            final payload = jsonDecode(req.body) as Map<String, dynamic>;
            payloads.add(payload);
            if (payloads.length == 1) return http.Response('', 503);
            return _json(
              _message(
                'sent',
                body: 'Bonjour',
                sender: 'me',
                client: payload['clientMsgId'] as String,
              ),
              201,
            );
          }
          if (req.url.queryParameters['cursor'] == 'older') {
            return _json({
              'items': [_message('first'), _message('old')],
              'hasMore': false,
            });
          }
          return _json({
            'items': [_message('first')],
            'hasMore': true,
            'nextCursor': 'older',
            'sequence': 10,
          });
        case '/api/v1/dm/conversations/chat/changes':
          if (denied) return http.Response('', 403);
          expect(req.url.queryParameters['afterSequence'], '10');
          changeCalls++;
          return _json({
            'items': [
              {'kind': 'DM_MESSAGE_HIDDEN', 'messageId': 'old'},
            ],
            'updates': [_message('first', body: 'Edited')],
            'hasMore': false,
            'nextSequence': 11,
            'resetRequired': false,
          });
        default:
          fail('Unexpected route ${req.url}');
      }
    });
    addTearDown(client.close);
    final thread = DmThread(DmApi(_api(client)), 'chat', onInboxChanged: () {});
    addTearDown(thread.dispose);
    await thread.load();
    await thread.older();
    expect(thread.messages.map((m) => m.id).toSet(), {'first', 'old'});
    final draft = const DmDraft(text: ' Bonjour ', replyTo: 'first').freeze();
    expect(
      draft.clientMsgId,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(await thread.send(draft), isFalse);
    expect(await thread.send(draft.freeze()), isTrue);
    expect(payloads[0], payloads[1]);
    expect(payloads[0], {
      'kind': 'TEXT',
      'body': 'Bonjour',
      'clientMsgId': draft.clientMsgId,
      'replyToMessageId': 'first',
    });
    await thread.sync();
    expect(changeCalls, 1);
    expect(thread.sequence, 11);
    expect(thread.messages.map((m) => m.id).toSet(), {'first', 'sent'});
    expect(thread.messages.firstWhere((m) => m.id == 'first').body, 'Edited');
    denied = true;
    await thread.sync();
    expect(thread.messages, isEmpty);
    expect(thread.conversation, isNull);
  });

  test(
    'corrections and room invitations use distinct verified service contracts',
    () async {
      final client = MockClient((req) async {
        final body = jsonDecode(req.body);
        if (req.url.path == '/api/v1/dm/conversations/chat/messages') {
          expect(body, {
            'clientMsgId': 'id',
            'kind': 'CORRECTION',
            'correctedBody': 'Bonjour',
            'replyToMessageId': 'first',
          });
          return _json(_message('correction'), 201);
        }
        expect(req.url.path, '/api/v1/voice-rooms/room/chat-invites');
        expect(body, {
          'targetUserId': 'peer',
          'conversationId': 'chat',
          'clientMessageId': 'invite',
        });
        return http.Response('', 204);
      });
      addTearDown(client.close);
      final api = _api(client);
      await DmApi(api).send(
        'chat',
        const DmDraft(
          text: 'Bonjour',
          kind: 'CORRECTION',
          replyTo: 'first',
          clientMsgId: 'id',
        ),
      );
      await RoomApi(api).inviteToChat(
        'room',
        targetUserId: 'peer',
        conversationId: 'chat',
        clientMessageId: 'invite',
      );
    },
  );

  test(
    'DM transient events are separate from the notification refresh cursor',
    () {
      final event = const ServerEvent(
        'DM_MESSAGE_CREATED',
        '{"conversationId":"chat","type":"DM_MESSAGE_CREATED"}',
        null,
      );
      final signal = inboxSignalFor(event);
      expect(signal?.dmEvent, event);
      expect(signal?.refresh, isFalse);
      expect(
        inboxSignalFor(const ServerEvent('DM_TYPING', '{}', null)),
        isNull,
      );
    },
  );
}
