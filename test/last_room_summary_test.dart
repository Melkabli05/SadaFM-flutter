import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/last_room_summary_card.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _ConnectedVoice extends LiveVoice {
  _ConnectedVoice(super.api);

  @override
  bool get connected => true;
}

const _snapshot = {
  'role': 'LISTENER',
  'isModerator': false,
  'room': {
    'id': 'room',
    'title': 'French practice',
    'hostId': 'host',
    'targetLanguage': 'fr',
    'participantCount': 2,
    'maxStageSeats': 4,
  },
  'snapshot': <String, dynamic>{},
};

void main() {
  testWidgets('only a completed session shows a dismissible recap', (
    tester,
  ) async {
    var leaveStatus = 503;
    final transport = MockClient((request) async {
      if (request.url.path.endsWith('/participants/snapshot')) {
        return http.Response(jsonEncode(_snapshot), 200);
      }
      return http.Response('', leaveStatus);
    });
    addTearDown(transport.close);
    final voice = _ConnectedVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: transport,
          accessToken: () async => 'token',
        ),
      ),
    )..roomId = 'room';
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [liveVoiceProvider.overrideWithValue(voice)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: SadaTheme.light,
          home: const Scaffold(body: LastRoomSummaryCard()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Last conversation'), findsNothing);

    await voice.refresh();
    expect(voice.joined?.room.title, 'French practice');
    await voice.leave();
    await tester.pump();
    expect(find.text('Last conversation'), findsNothing);

    leaveStatus = 204;
    await voice.leave();
    await tester.pumpAndSettle();
    expect(find.text('Last conversation'), findsOneWidget);
    expect(find.text('French practice · Less than a minute'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss conversation recap'));
    await tester.pumpAndSettle();
    expect(find.text('Last conversation'), findsNothing);
    expect(voice.lastRoomSummary, isNull);
  });
}
