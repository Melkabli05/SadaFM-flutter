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
  testWidgets(
    'shared header stays compact and action targets retain their size',
    (tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var minimizes = 0;
      var leaves = 0;
      const roomName = 'English practice with stories and morning coffee';
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              appBar: roomHeaderBar(
                context,
                title: const RoomHeaderTitle(
                  title: roomName,
                  language: 'en',
                  count: 16,
                ),
                onMinimize: () => minimizes++,
                actions: [
                  RoomHeaderButton(
                    kind: RoomHeaderAction.invite,
                    onPressed: () {},
                  ),
                  RoomHeaderButton(
                    kind: RoomHeaderAction.leave,
                    onPressed: () => leaves++,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final appBar = find.byType(AppBar);
      expect(tester.widget<AppBar>(appBar).toolbarHeight, 56);
      expect(tester.widget<Text>(find.text(roomName)).style?.fontSize, 16);
      final minimize = find.byTooltip('Minimize room');
      final leave = find.byTooltip('Leave room');
      expect(tester.getSize(minimize).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(leave).width, greaterThanOrEqualTo(48));
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel(roomName), findsOneWidget);
      semantics.dispose();
      await tester.tap(minimize);
      await tester.tap(leave);
      expect(minimizes, 1);
      expect(leaves, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('header actions remain usable with narrow RTL and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SadaTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            appBar: roomHeaderBar(
              context,
              title: const RoomHeaderTitle(
                title: 'نتحدث عن السفر والثقافات المختلفة',
                language: 'ar',
                count: 23,
              ),
              onMinimize: () {},
              actions: [
                RoomHeaderButton(
                  key: const ValueKey('rtl-invite'),
                  kind: RoomHeaderAction.invite,
                  onPressed: () {},
                ),
                RoomHeaderButton(
                  key: const ValueKey('rtl-leave'),
                  kind: RoomHeaderAction.leave,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final title = find.text('نتحدث عن السفر والثقافات المختلفة');
    final titleStyle = tester.widget<Text>(title).style!;
    expect(
      MediaQuery.textScalerOf(tester.element(title))
          .scale(titleStyle.fontSize!),
      32,
    );
    final minimize = find.byKey(const ValueKey('room-header-minimize'));
    final leave = find.byKey(const ValueKey('rtl-leave'));
    expect(
      tester.getCenter(minimize).dx,
      greaterThan(tester.getCenter(leave).dx),
    );
    expect(leave.hitTestable(), findsOneWidget);
    expect(
      find.byKey(const ValueKey('rtl-invite')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('Invite keeps the group icon and only gains a label with space', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var invites = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            appBar: roomHeaderBar(
              context,
              title: const RoomHeaderTitle(
                title: 'English practice',
                language: 'en',
                count: 8,
              ),
              onMinimize: () {},
              actions: [
                RoomHeaderButton(
                  kind: RoomHeaderAction.invite,
                  onPressed: () => invites++,
                ),
                RoomHeaderButton(
                  kind: RoomHeaderAction.leave,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.group_add_outlined), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    expect(find.text('Invite'), findsNothing);
    await tester.tap(find.byTooltip('Invite someone'));
    expect(invites, 1);
    tester.view.physicalSize = const Size(500, 800);
    await tester.pumpAndSettle();
    expect(find.text('Invite'), findsOneWidget);
    expect(find.byIcon(Icons.group_add_outlined), findsOneWidget);
    await tester.tap(find.text('Invite'));
    expect(invites, 2);
    expect(tester.takeException(), isNull);
  });
}
