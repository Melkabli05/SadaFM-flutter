import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_bluetooth_permission_notice.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('denied permission has a narrow Arabic recovery action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SadaTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.7)),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  RoomBluetoothPermissionNotice(
                    state: RoomBluetoothPermissionState.denied,
                    busy: false,
                    onRetry: () async => retried = true,
                    onOpenSettings: () async {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('حاول مجددًا'), findsOneWidget);
    await tester.tap(find.text('حاول مجددًا'));
    await tester.pump();
    expect(retried, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('permanent denial links to app settings', (tester) async {
    var openedSettings = false;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RoomBluetoothPermissionNotice(
            state: RoomBluetoothPermissionState.permanentlyDenied,
            busy: false,
            onRetry: () async {},
            onOpenSettings: () async => openedSettings = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open settings'));
    await tester.pump();
    expect(openedSettings, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('granted permission does not render a notice', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RoomBluetoothPermissionNotice(
            state: RoomBluetoothPermissionState.granted,
            busy: false,
            onRetry: () async {},
            onOpenSettings: () async {},
          ),
        ),
      ),
    );

    expect(find.text('Try again'), findsNothing);
    expect(find.text('Open settings'), findsNothing);
  });
}
