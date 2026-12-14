import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('room context wraps for narrow Arabic with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const room = ListedRoom(
      'room-1',
      'Practice',
      'نتحدث عن السفر والثقافات المختلفة',
      'en',
      'Host',
      3,
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SadaTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.7)),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: RoomContextHeader(room: room),
          ),
        ),
      ),
    );

    final language = find.text('الإنجليزية');
    final attendance = find.textContaining('مشارك');
    expect(language, findsOneWidget);
    expect(attendance, findsOneWidget);
    expect(
      tester.getTopLeft(attendance).dy,
      greaterThan(tester.getTopLeft(language).dy),
    );
    expect(find.text('نتحدث عن السفر والثقافات المختلفة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
