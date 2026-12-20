import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_message_bubble.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_availability_provider.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

String _id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

String _event(List<String> ids, List<String> available) =>
    'data: ${jsonEncode({'type': 'ROOM_AVAILABILITY', 'roomIds': ids, 'availableRoomIds': available})}\n\n';

DmMessage _invitation(int n) => DmMessage.fromJson({
  'id': 'message-$n',
  'conversationId': 'thread',
  'senderId': 'peer',
  'clientMsgId': 'client-$n',
  'kind': 'ROOM_INVITE',
  'deleted': false,
  'createdAt': '2026-12-19T00:00:00Z',
  'invitation': {
    'roomId': _id(n),
    'title': 'Practice $n',
    'targetLanguage': 'en',
  },
});

void main() {
  test('scope is validated, deduplicated, bounded and stable', () {
    expect(roomAvailabilityScope(['invalid']), isNull);
    final source = [for (var i = 1; i <= 70; i++) _id(i)];
    final result = roomAvailabilityScope([...source, source.first, 'invalid'])!
        .split(',');
    expect(result, hasLength(64));
    expect(result, source.take(64));
    final prioritized = roomAvailabilityScope(
      source,
      priority: _id(70),
    )!.split(',');
    expect(prioritized, hasLength(64));
    expect(prioritized, contains(_id(70)));
    expect(prioritized, isNot(contains(_id(64))));
    expect(
      roomAvailabilityScope([_id(2), _id(1), _id(2)]),
      roomAvailabilityScope([_id(1), _id(2)]),
    );
  });

  test('authenticated exact-ID SSE updates membership and suppresses duplicate frames', () async {
    final ids = [_id(1), _id(2)];
    final scope = roomAvailabilityScope(ids)!;
    var requests = 0;
    final transport = MockClient((request) async {
      requests++;
      expect(request.url.path, '/api/v1/voice-rooms/feed');
      expect(request.url.queryParameters, {'availabilityRoomIds': scope});
      expect(request.headers['authorization'], 'Bearer fixture');
      expect(request.headers['accept'], 'text/event-stream');
      return http.Response(
        _event(ids, ids) +
            _event(ids, ids.reversed.toList()) +
            _event(ids, [ids.first]),
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    });
    addTearDown(transport.close);
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: transport,
      accessToken: () async => 'fixture',
    );
    final snapshots = await watchRoomAvailability(
      api,
      transport,
      scope,
    ).take(2).toList();
    expect(snapshots, [
      ids.toSet(),
      {ids.first},
    ]);
    expect(requests, 1);
  });

  test(
    'wrong scope, leaked IDs and old directory payloads fail closed',
    () async {
      final ids = [_id(1), _id(2)];
      final scope = roomAvailabilityScope(ids)!;
      for (final payload in [
        _event([ids.first, _id(3)], [ids.first]),
        _event(ids, [_id(3)]),
        _event([ids.first, ids.first], [ids.first]),
        'data: {"type":"SNAPSHOT","rooms":[]}\n\n',
      ]) {
        final transport = MockClient(
          (_) async => http.Response(
            payload,
            200,
            headers: {'content-type': 'text/event-stream'},
          ),
        );
        final api = ApiClient(
          origin: Uri.https('rooms.test'),
          client: transport,
          accessToken: () async => 'fixture',
        );
        await expectLater(
          watchRoomAvailability(api, transport, scope),
          emitsError(isA<FormatException>()),
        );
        transport.close();
      }
    },
  );

  testWidgets(
    'two invitation cards share one stream and react to authorization changes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var listens = 0;
      final controller = StreamController<Set<String>>.broadcast(
        onListen: () => listens++,
      );
      addTearDown(controller.close);
      final scope = roomAvailabilityScope([_id(1), _id(2)])!;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: SafeArea(
                child: ListView(
                  children: [
                    for (var n = 1; n <= 2; n++)
                      DmMessageBubble(
                        message: _invitation(n),
                        own: false,
                        active: true,
                        invitationScope: scope,
                      ),
                  ],
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/room/:id',
            builder: (_, state) =>
                Scaffold(body: Text('Joined ${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roomAvailabilityProvider(scope)
                .overrideWith((_) => controller.stream),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(listens, 1);
      expect(find.text('Room availability not confirmed'), findsNWidgets(2));
      expect(find.text('Join room'), findsNothing);
      controller.add({_id(1), _id(2)});
      await tester.pumpAndSettle();
      expect(find.text('Live now'), findsNWidgets(2));
      expect(find.text('Join room'), findsNWidgets(2));
      controller.add({_id(2)});
      await tester.pumpAndSettle();
      expect(find.text('This room is no longer available'), findsOneWidget);
      expect(
        find.text('Room ended'),
        findsNothing,
      ); // Removed is not necessarily closed.
      expect(find.text('Join room'), findsOneWidget);
      controller.addError(const FormatException('disconnect'));
      await tester.pumpAndSettle();
      expect(find.text('Room availability not confirmed'), findsNWidgets(2));
      expect(find.text('Join room'), findsNothing);
      expect(find.text('Check room'), findsNWidgets(2));
      await tester.tap(find.text('Check room').first);
      await tester.pumpAndSettle();
      expect(listens, 2);
      controller.add({_id(2)});
      await tester.pumpAndSettle();
      expect(find.text('Join room'), findsOneWidget);
      await tester.tap(find.text('Join room'));
      await tester.pumpAndSettle();
      expect(find.text('Joined ${_id(2)}'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
