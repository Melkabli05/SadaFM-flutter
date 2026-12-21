import 'package:flutter_test/flutter_test.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _PickerVoice extends LiveVoice {
  _PickerVoice(super.api);

  @override
  bool get connected => true;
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

  testWidgets('burst overlay shows only the newest three and ignores touches', (
    tester,
  ) async {
    final voice = _PickerVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => http.Response('', 204)),
          accessToken: () async => 'test-token',
        ),
      ),
    );
    addTearDown(voice.dispose);
    voice.reactionBursts = [
      for (var index = 0; index < 6; index++)
        RoomReactionBurst(index, 'sender', 'CLAP', '$index'),
    ];
    for (final reduceMotion in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reduceMotion),
              child: Scaffold(body: RoomReactionBursts(voice)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RoomReactionPulse), findsNWidgets(3));
      expect(find.text('2'), findsNothing);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('5').hitTestable(), findsNothing);
      final transition = find.descendant(
        of: find.byType(RoomReactionPulse),
        matching: find.byType(TweenAnimationBuilder<double>),
      );
      expect(transition, reduceMotion ? findsNothing : findsNWidgets(3));
    }
  });

  testWidgets(
    'reaction strip scrolls with accessible buttons in a narrow RTL room',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final selected = <(String, String)>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: ThemeData.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: RoomReactionStrip(onReaction: selected.add)),
        ),
      );

      final strip = find.byKey(const ValueKey('room-reaction-strip'));
      final first = find.byKey(const ValueKey('room-reaction-THUMBS_UP'));
      final last = find.byKey(const ValueKey('room-reaction-THANKS'));
      expect(tester.getSize(first), const Size.square(48));
      expect(last.hitTestable(), findsNothing);
      await tester.drag(strip, const Offset(365, 0));
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      await tester.tap(last);
      expect(selected.single.$1, 'THANKS');
      expect(tester.takeException(), isNull);
    },
  );
}
