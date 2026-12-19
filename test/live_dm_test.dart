import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/live_dm_thread_screen.dart';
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

class _Member extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('me', 'Me', 'me', 'en', ['fr'], '', null);
}

Widget _app(
  ApiClient api,
  Widget screen, {
  Locale locale = const Locale('en'),
  double scale = 1,
}) => ProviderScope(
  overrides: [
    userClientProvider.overrideWithValue(api),
    roomClientProvider.overrideWithValue(api),
    memberProfileProvider.overrideWith(_Member.new),
    inboxEventsProvider.overrideWith((_) => const Stream.empty()),
  ],
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData.dark(useMaterial3: true),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: screen,
  ),
);

void main() {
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
