import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAlertDialog, CupertinoSheetRoute;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

class _Voice extends LiveVoice {
  _Voice(super.api);

  void signalSession(String? id) {
    roomId = id;
    notifyListeners();
  }
}

Widget _app(TargetPlatform platform, WidgetBuilder content) => MaterialApp(
  theme: ThemeData(platform: platform),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Builder(builder: content)),
);

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('room list uses the expected sheet on ${platform.name}', (
      tester,
    ) async {
      final api = ApiClient(
        origin: Uri.https('rooms.test'),
        client: MockClient((_) => throw StateError('Unexpected request')),
        accessToken: () async => 'test',
      );
      addTearDown(api.client.close);
      final voice = _Voice(RoomApi(api))
        ..roomId = 'current'
        ..draft = 'Draft';
      addTearDown(voice.dispose);
      bool? cupertinoRoute;
      await tester.pumpWidget(
        _app(
          platform,
          (context) => TextButton(
            onPressed: () async => showRoomSessionSheet<void>(
              context: context,
              voice: voice,
              adaptiveSheet: true,
              isScrollControlled: true,
              builder: (context) {
                cupertinoRoute = ModalRoute.of(context) is CupertinoSheetRoute;
                return ListView(
                  controller: roomSheetScrollController(context),
                  children: const [Text('Audience fixture')],
                );
              },
            ),
            child: const Text('Open list'),
          ),
        ),
      );
      await tester.tap(find.text('Open list'));
      await tester.pumpAndSettle();
      final ios = platform == TargetPlatform.iOS;
      expect(cupertinoRoute, ios);
      expect(find.byType(BottomSheet), ios ? findsNothing : findsOneWidget);
      expect(find.text('Close'), ios ? findsOneWidget : findsNothing);
      voice.signalSession('current');
      await tester.pumpAndSettle();
      expect(find.text('Audience fixture'), findsOneWidget);
      expect(voice.draft, 'Draft');

      // Losing the room dismisses only this sheet.
      voice.signalSession(null);
      await tester.pumpAndSettle();
      expect(find.text('Audience fixture'), findsNothing);
      expect(find.text('Open list'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('iOS confirmation cannot act after the room is released', (
    tester,
  ) async {
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: MockClient((_) => throw StateError('Unexpected request')),
      accessToken: () async => 'test',
    );
    addTearDown(api.client.close);
    final voice = _Voice(RoomApi(api))..roomId = 'current';
    addTearDown(voice.dispose);
    bool? result;
    await tester.pumpWidget(
      _app(
        TargetPlatform.iOS,
        (context) => TextButton(
          onPressed: () async {
            result = await confirmRoomSessionAction(
              context,
              voice,
              'End room?',
              action: 'End room',
              isDestructive: true,
            );
          },
          child: const Text('Ask first'),
        ),
      ),
    );
    await tester.tap(find.text('Ask first'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    voice.signalSession('replacement');
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(result, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preview invite details open only on tap and expire locally', (
    tester,
  ) async {
    final container = await openPreviewRoom(
      tester,
      'micro-mic',
      size: const Size(390, 844),
    );
    expect(find.byType(BottomSheet), findsNothing);
    final details = find.byKey(const ValueKey('room-micro-mic-invite-details'));
    expect(details, findsOneWidget);
    await tester.tap(details);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Accept')),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 46));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: sheet, matching: find.text('Accept')),
      findsNothing,
    );
    expect(container.read(roomSessionProvider).onStage, isFalse);
    expect(tester.takeException(), isNull);
  });
}
