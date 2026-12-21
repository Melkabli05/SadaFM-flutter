import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/swipe_action_reveal.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('inbox swipe only reveals the action in $direction', (
      tester,
    ) async {
      final fixture = await _pumpInbox(tester, direction: direction);
      final inline = direction == TextDirection.ltr ? -1.0 : 1.0;
      final row = find.text('First chat');
      final archive = find.byTooltip('Archive first chat');

      await tester.drag(row, Offset(-90 * inline, 0));
      await tester.pumpAndSettle();
      final pin = find.byTooltip('Pin first chat');
      expect(pin.hitTestable(), findsOneWidget);
      expect(fixture.actions, isEmpty);
      await tester.tap(pin);
      await tester.pumpAndSettle();
      expect(fixture.actions, ['pin first']);
      fixture.actions.clear();

      await tester.drag(row, Offset(30 * inline, 0));
      await tester.pumpAndSettle();
      expect(archive, findsNothing);

      final drag = await tester.startGesture(tester.getCenter(row));
      await drag.moveBy(Offset(90 * inline, 0));
      await tester.pump();
      expect(archive.hitTestable(), findsNothing);
      await drag.up();
      await tester.pumpAndSettle();

      expect(archive.hitTestable(), findsOneWidget);
      expect(fixture.actions, isEmpty);

      await tester.drag(find.text('Second chat'), Offset(90 * inline, 0));
      await tester.pumpAndSettle();
      expect(archive, findsNothing);
      expect(find.byTooltip('Archive second chat'), findsOneWidget);
      expect(fixture.actions, isEmpty);
      expect(find.byTooltip('Mute second chat').hitTestable(), findsOneWidget);

      await tester.tap(find.byTooltip('Mute second chat'));
      await tester.pumpAndSettle();
      expect(fixture.actions, ['mute second']);

      await tester.drag(find.text('Second chat'), Offset(90 * inline, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Outside'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Archive second chat'), findsNothing);

      await tester.drag(row, Offset(90 * inline, 0));
      await tester.pumpAndSettle();
      await tester.tap(archive);
      await tester.pumpAndSettle();
      expect(fixture.actions, ['mute second', 'archive first']);
      expect(archive, findsNothing);
    });
  }

  testWidgets('edge stays free and the row follows an inboard drag', (
    tester,
  ) async {
    final fixture = await _pumpInbox(
      tester,
      direction: TextDirection.ltr,
      gestureInsets: const EdgeInsets.symmetric(horizontal: 36),
    );
    final row = find.text('First chat');
    final y = tester.getCenter(row).dy;
    final edge = await tester.startGesture(Offset(30, y));
    await edge.moveBy(const Offset(100, 0));
    await edge.up();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pin first chat'), findsNothing);

    final drag = await tester.startGesture(tester.getCenter(row));
    await drag.moveBy(const Offset(-32, 0));
    await tester.pump();
    final afterRecognition = tester.getCenter(row).dx;
    await drag.moveBy(const Offset(-39, 0));
    await tester.pump();
    expect(tester.getCenter(row).dx, closeTo(afterRecognition - 39, .5));
    await drag.up();
    await tester.pump();
    expect(find.byTooltip('Archive first chat').hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Archive first chat').hitTestable(), findsOneWidget);
    expect(fixture.actions, isEmpty);
  });

  testWidgets(
    'reveal uses full-height stadium pills with a stronger outer action',
    (tester) async {
      await _pumpInbox(
        tester,
        direction: TextDirection.ltr,
        highContrast: true,
      );
      final row = find.text('First chat');
      final archive = find.byTooltip('Archive first chat');
      final mute = find.byTooltip('Mute first chat');
      expect(archive, findsNothing);
      await tester.drag(row, const Offset(-100, 0));
      await tester.pumpAndSettle();
      IconButton button(Finder tooltip) => tester.widget(
        find.ancestor(of: tooltip, matching: find.byType(IconButton)),
      );
      final muteRect = tester.getRect(mute);
      final archiveRect = tester.getRect(archive);
      expect(muteRect.size, const Size(50, 64));
      expect(archiveRect.size, muteRect.size);
      expect(archiveRect.left - muteRect.right, 2);
      expect(button(archive).style!.shape!.resolve({}), const StadiumBorder());
      final colors = Theme.of(tester.element(archive)).colorScheme;
      expect(
        button(archive).style!.backgroundColor!.resolve({}),
        colors.primary,
      );
      expect(
        button(mute).style!.backgroundColor!.resolve({}),
        colors.primaryContainer,
      );
    },
  );

  testWidgets('vertical scroll works and reduced motion settles immediately', (
    tester,
  ) async {
    final fixture = await _pumpInbox(
      tester,
      direction: TextDirection.ltr,
      reducedMotion: true,
    );
    final row = find.text('First chat');
    final archive = find.byTooltip('Archive first chat');

    await tester.drag(row, const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(fixture.scroll.offset, greaterThan(0));
    expect(archive, findsNothing);
    fixture.scroll.jumpTo(0);
    await tester.pump();

    await tester.drag(row, const Offset(-100, 0));
    await tester.pump();
    expect(archive.hitTestable(), findsOneWidget);
    await tester.drag(row, const Offset(100, 0));
    await tester.pump();
    expect(archive, findsNothing);
    expect(fixture.actions, isEmpty);
  });
}

Future<({List<String> actions, ScrollController scroll})> _pumpInbox(
  WidgetTester tester, {
  required TextDirection direction,
  bool reducedMotion = false,
  EdgeInsets gestureInsets = EdgeInsets.zero,
  bool highContrast = false,
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final scroll = ScrollController();
  addTearDown(scroll.dispose);
  final actions = <String>[];
  String? opened;
  SwipeRevealSide? openedSide;
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(320, 640),
            disableAnimations: reducedMotion,
            systemGestureInsets: gestureInsets,
            highContrast: highContrast,
          ),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => ListView(
                controller: scroll,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final (id, title) in [
                    ('first', 'First chat'),
                    ('second', 'Second chat'),
                  ])
                    SwipeActionReveal(
                      side: opened == id ? openedSide : null,
                      onSideChanged: (side) => setState(() {
                        if (side != null || opened == id) {
                          opened = side == null ? null : id;
                          openedSide = side;
                        }
                      }),
                      leadingActions: [
                        (
                          label: 'Pin $id chat',
                          icon: Icons.push_pin_outlined,
                          onPressed: () => actions.add('pin $id'),
                        ),
                      ],
                      actions: [
                        (
                          label: 'Mute $id chat',
                          icon: Icons.notifications_off_outlined,
                          onPressed: () => actions.add('mute $id'),
                        ),
                        (
                          label: 'Archive $id chat',
                          icon: Icons.archive_outlined,
                          onPressed: () => actions.add('archive $id'),
                        ),
                      ],
                      child: SizedBox(
                        height: 64,
                        child: Center(child: Text(title)),
                      ),
                    ),
                  const SizedBox(
                    height: 64,
                    child: Center(child: Text('Outside')),
                  ),
                  const SizedBox(height: 1000),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return (actions: actions, scroll: scroll);
}
