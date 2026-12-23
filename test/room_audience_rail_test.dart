import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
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
      expect(tester.widget(count), isA<FilledButton>());
      expect(
        tester.widget<FilledButton>(count).style?.sizeVariant,
        ButtonSizeVariant.xSmall,
      );
      expect(find.text('Listening · 20'), findsNothing);
      expect(
        find.descendant(of: count, matching: find.text('+15')),
        findsOneWidget,
      );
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

  testWidgets('320dp Arabic RTL shows two names and the undisplayed count', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var audienceCalls = 0;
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
            onViewAll: () => audienceCalls++,
            avatarBuilder: (context, index) => RoomAudienceAvatar(
              key: ValueKey('rtl-listener-$index'),
              name: 'مستمع $index',
              onPressed: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rail = find.byKey(const ValueKey('room-listener-avatars'));
    final count = find.byKey(const ValueKey('room-listener-count'));
    final first = find.byKey(const ValueKey('rtl-listener-0'));
    expect(find.text('مستمع 0'), findsOneWidget);
    expect(find.text('مستمع 1'), findsOneWidget);
    expect(find.text('مستمع 2'), findsNothing);
    final undisplayed = NumberFormat.compact(locale: 'ar').format(13);
    expect(
      find.descendant(of: count, matching: find.text('+$undisplayed')),
      findsOneWidget,
    );
    expect(tester.getTopLeft(count).dx, lessThan(tester.getTopLeft(first).dx));
    expect(tester.getSize(first).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(count).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(count).height, greaterThanOrEqualTo(48));
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('المستمعون: 15'), findsOneWidget);
    semantics.dispose();
    final firstPosition = tester.getTopLeft(first);
    await tester.drag(rail, const Offset(130, 0));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: rail, matching: find.byType(Scrollable)),
      findsNothing,
    );
    expect(tester.getTopLeft(first), firstPosition);
    await tester.tap(find.byTooltip('عرض جميع المستمعين'));
    expect(audienceCalls, 1);
    expect(tester.takeException(), isNull);
  });
}
