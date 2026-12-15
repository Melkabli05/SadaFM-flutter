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
    final voice = _PickerVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => http.Response('', 204)),
          accessToken: () async => 'test-token',
        ),
      ),
    )..fresh = true;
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
}
