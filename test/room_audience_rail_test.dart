import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_rail.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'fixed audience shows fitting avatars and opens the full roster',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var audienceCalls = 0;
      var profileCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: RoomAudienceRail(
                count: 20,
                avatarCount: 15,
                onViewAll: () => audienceCalls++,
                avatarBuilder: (context, index) => RoomAudienceAvatar(
                  key: ValueKey('listener-$index'),
                  name: 'Listener $index',
                  onPressed: () => profileCalls++,
                ),
              ),
            ),
          ),
        ),
      );
      final rail = find.byKey(const ValueKey('room-listener-avatars'));
      final audience = find.byTooltip('View all listeners');
      final lastListener = find.byKey(const ValueKey('listener-14'));
      final count = find.byKey(const ValueKey('room-listener-count'));
      expect(find.text('Listening · 20'), findsNothing);
      expect(
        find.descendant(of: count, matching: find.text('20')),
        findsOneWidget,
      );
      expect(find.text('+5'), findsNothing);
      expect(find.byIcon(Icons.headphones_outlined), findsOneWidget);
      final first = find.byKey(const ValueKey('listener-0'));
      expect(
        find.descendant(of: first, matching: find.text('Listener 0')),
        findsOneWidget,
      );
      expect(tester.getSize(first).width, 48);
      expect(tester.getTopLeft(rail).dx, lessThan(tester.getTopLeft(count).dx));
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel('Listening: 20'), findsOneWidget);
      semantics.dispose();
      expect(lastListener, findsNothing);
      final firstPosition = tester.getTopLeft(first);
      await tester.drag(rail, const Offset(-125, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(first), firstPosition);
      expect(
        find.descendant(of: rail, matching: find.byType(Scrollable)),
        findsNothing,
      );
      await tester.tap(first);
      expect(profileCalls, 1);
      expect(audienceCalls, 0);
      await tester.tap(audience);
      expect(audienceCalls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('large Arabic names fit the avatar rail', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: RoomAudienceRail(
            count: 15,
            avatarCount: 15,
            onViewAll: () {},
            avatarBuilder: (context, index) =>
                const RoomAudienceAvatar(name: 'مستمع'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rail = find.byKey(const ValueKey('room-listener-avatars'));
    expect(tester.getSize(rail).height, 64);
    await tester.drag(rail, const Offset(130, 0));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: rail, matching: find.byType(Scrollable)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
