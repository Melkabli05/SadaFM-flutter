import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActionSheet;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/data/room_audio_routes.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audio_routes_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _speaker = (id: 1, kind: RoomAudioRouteKind.speaker, name: null);
const _headphones = (
  id: 2,
  kind: RoomAudioRouteKind.bluetooth,
  name: 'Test headset',
);

class _Routes extends RoomAudioRoutePlatform {
  RoomAudioRoute current = _speaker;
  List<RoomAudioRoute> choices = const [_speaker, _headphones];
  bool fail = false;
  final selected = <int>[];

  @override
  Future<RoomAudioRoutes> read() async => (current: current, choices: choices);

  @override
  Future<bool> select(int id) async {
    selected.add(id);
    return !fail;
  }
}

Widget _app(Widget child, {TargetPlatform platform = TargetPlatform.android}) =>
    MaterialApp(
      theme: SadaTheme.light.copyWith(platform: platform),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('selection follows the OS, not the tapped device', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final routes = _Routes();
    await tester.pumpWidget(
      _app(
        RoomAudioRoutesSheet(
          enabled: true,
          platform: routes,
          onPreference: (_) async => throw StateError('Unexpected fallback'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Current: Speaker'), findsOneWidget);
    await tester.tap(find.text('Test headset'));
    await tester.pumpAndSettle();
    expect(routes.selected, [2]);
    expect(find.text('Current: Speaker'), findsNothing);
    expect(find.bySemanticsLabel('Current: Speaker'), findsOneWidget);
    routes.current = _headphones;
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Current: Test headset'), findsOneWidget);
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Test headset'),
    );
    expect(tile.selected, isTrue);
    routes.current = _speaker;
    routes.choices = const [_speaker];
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Test headset'), findsNothing);
    expect(find.bySemanticsLabel('Current: Speaker'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('failed switching preserves the confirmed route', (tester) async {
    final semantics = tester.ensureSemantics();
    final routes = _Routes()..fail = true;
    await tester.pumpWidget(
      _app(
        RoomAudioRoutesSheet(
          enabled: true,
          platform: routes,
          onPreference: (_) async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test headset'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't change audio output."), findsOneWidget);
    expect(find.bySemanticsLabel('Current: Speaker'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('offline iOS preview uses a Cupertino action sheet', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showPreviewRoomAudioRoutes(context),
            child: const Text('Open audio'),
          ),
        ),
        platform: TargetPlatform.iOS,
      ),
    );
    await tester.tap(find.text('Open audio'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(find.text('Audio output · Demo preview'), findsOneWidget);
    expect(find.bySemanticsLabel('Current: Speaker'), findsOneWidget);
    await tester.tap(find.text('Bluetooth device'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Current: Bluetooth device'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
