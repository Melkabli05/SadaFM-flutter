import 'package:flutter_test/flutter_test.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/room_reaction.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _PickerVoice extends LiveVoice {
  _PickerVoice(super.api);
  final sent = <String>[];

  @override
  bool get connected => true;

  @override
  Future<bool> sendReaction(String reaction) async {
    sent.add(reaction);
    return true;
  }
}

void main() {
  test(
    'room reactions use the authenticated service route and enum payload',
    () async {
      late http.Request request;
      final api = RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((value) async {
            request = value;
            return http.Response('', 202);
          }),
          accessToken: () async => 'test-token',
        ),
      );

      final response = await api.reactToRoom('room-1', 'THANKS');

      expect(response.status, 202);
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/voice-rooms/room-1/reactions');
      expect(request.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), {'reaction': 'THANKS'});
    },
  );

  testWidgets('reaction picker submits the selected service reaction', (
    tester,
  ) async {
    final voice =
        _PickerVoice(
            RoomApi(
              ApiClient(
                origin: Uri.https('rooms.test'),
                client: MockClient((_) async => http.Response('', 204)),
                accessToken: () async => 'test-token',
              ),
            ),
          )
          ..fresh = true
          ..roomId = 'room-1';
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: RoomReactions(voice)),
      ),
    );

    final control = find.byTooltip('React');
    expect(tester.getSize(control), const Size(48, 48));
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(find.text('React to the room'), findsOneWidget);
    await tester.tap(find.byTooltip('Applause'));
    await tester.pumpAndSettle();

    expect(voice.sent, ['CLAP']);
  });
  testWidgets(
    'stage reactions combine counts without shifting the conversation',
    (tester) async {
      const stage = SizedBox(
        height: 160,
        width: 310,
        key: ValueKey('stage-fixture'),
      );
      Widget scene(List<RoomReactionBurst> bursts) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Column(
            children: [
              RoomReactionStage(bursts: bursts, child: stage),
              const Text('Comment in view'),
            ],
          ),
        ),
      );
      await tester.pumpWidget(scene(const []));
      final comment = find.text('Comment in view');
      final initial = tester.getRect(comment);
      await tester.pumpWidget(
        scene(const [
          RoomReactionBurst(1, 'a', 'HEART', '❤️'),
          RoomReactionBurst(2, 'a', 'FIRE', '🔥'),
          RoomReactionBurst(3, 'b', 'FIRE', '🔥'),
          RoomReactionBurst(4, 'c', 'THUMBS_UP', '👍'),
          RoomReactionBurst(5, 'a', 'CLAP', '👏'),
        ]),
      );
      expect(find.text('🔥 2'), findsOneWidget);
      expect(find.text('👏'), findsOneWidget);
      expect(find.text('❤️'), findsNothing);
      expect(tester.getRect(comment), initial);
      expect(
        tester
            .widget<TweenAnimationBuilder<double>>(
              find.byKey(const ValueKey('stage-reaction-3')),
            )
            .duration,
        Duration.zero,
      );
      await tester.pumpWidget(scene(const []));
      expect(find.text('🔥 2'), findsNothing);
      expect(tester.getRect(comment), initial);
    },
  );
}
