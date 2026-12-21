import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

void main() {
  Widget app({
    required ValueChanged<int> select,
    required VoidCallback create,
    bool rtl = false,
    double scale = 1,
    bool reduceMotion = false,
    bool hideCreateOnThird = false,
  }) => MaterialApp(
    theme: SadaTheme.dark,
    home: Builder(
      builder: (context) => Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduceMotion,
          ),
          child: Scaffold(
            bottomNavigationBar: _NavFixture(
              rtl: rtl,
              hideCreateOnThird: hideCreateOnThird,
              onSelect: select,
              onCreate: create,
            ),
          ),
        ),
      ),
    ),
  );

  void viewport(WidgetTester tester, double width) {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('rapid selection leaves the trailing create target stationary', (
    tester,
  ) async {
    viewport(tester, 400);
    final selected = <int>[];
    var created = 0;
    await tester.pumpWidget(app(select: selected.add, create: () => created++));
    final fab = find.byKey(const ValueKey('sada-nav-create'));
    final original = tester.getRect(fab);
    Finder destination(int i) =>
        find.byKey(ValueKey('sada-nav-destination-$i'));
    expect(find.byKey(const ValueKey('sada-nav-capsule')), findsOneWidget);
    expect(tester.getSize(fab), const Size(56, 56));
    expect(tester.getSize(destination(2)).width, greaterThanOrEqualTo(48));

    final pill = find.byKey(const ValueKey('sada-nav-selection-pill'));
    await tester.tap(destination(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final interrupted = tester.getRect(pill);
    await tester.tap(destination(3));
    await tester.pump();
    expect(tester.getRect(pill), interrupted);
    await tester.pumpAndSettle();

    expect(selected, [1, 3]);
    expect(tester.getRect(fab), original);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Rooms'), findsNothing);
    await tester.tap(fab);
    expect(created, 1);
    expect(selected, [1, 3]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '320 dp tall window with large RTL labels uses the labeled fallback',
    (tester) async {
      viewport(tester, 320);
      tester.view.physicalSize = const Size(320, 1200);
      final selected = <int>[];
      await tester.pumpWidget(
        app(
          select: selected.add,
          create: () {},
          rtl: true,
          scale: 2,
          reduceMotion: true,
        ),
      );
      final fallback = find.byKey(const ValueKey('sada-nav-labeled'));
      expect(fallback, findsOneWidget);
      for (final name in ['الغرف', 'الأشخاص', 'التنبيهات', 'الملف الشخصي']) {
        expect(find.text(name), findsOneWidget);
      }
      final fab = tester.getCenter(
        find.byKey(const ValueKey('sada-nav-create')),
      );
      expect(fab.dx, lessThan(tester.getCenter(fallback).dx));
      await tester.tap(find.byKey(const ValueKey('sada-nav-destination-2')));
      await tester.pump();
      expect(selected, [2]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pill and label width ease on one clock without overshoot', (
    tester,
  ) async {
    viewport(tester, 440);
    await tester.pumpWidget(app(select: (_) {}, create: () {}));
    final pill = find.byKey(const ValueKey('sada-nav-selection-pill'));
    final target = find.byKey(const ValueKey('sada-nav-destination-2'));
    final startLeft = tester.getRect(pill).left;
    final startWidth = tester.getSize(target).width;
    await tester.tap(target);
    await tester.pump();
    expect(tester.getRect(pill).left, closeTo(startLeft, .1));
    expect(tester.getSize(target).width, closeTo(startWidth, .1));

    final frames = <(double, double)>[];
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      frames.add((tester.getRect(pill).left, tester.getSize(target).width));
    }
    await tester.pumpAndSettle();
    final endLeft = tester.getRect(pill).left;
    final endWidth = tester.getSize(target).width;
    var prior = startLeft;
    for (final (left, width) in frames) {
      expect(left, greaterThanOrEqualTo(prior - .01));
      expect(left, lessThanOrEqualTo(endLeft + .01));
      expect(
        (width - startWidth) / (endWidth - startWidth),
        closeTo((left - startLeft) / (endLeft - startLeft), .02),
      );
      prior = left;
    }
  });

  testWidgets('Chats can hide Create without snapping the pill or dock', (
    tester,
  ) async {
    viewport(tester, 440);
    await tester.pumpWidget(
      app(select: (_) {}, create: () {}, hideCreateOnThird: true),
    );
    final dock = find.byKey(const ValueKey('sada-nav-capsule'));
    final pill = find.byKey(const ValueKey('sada-nav-selection-pill'));
    final target = find.byKey(const ValueKey('sada-nav-destination-2'));
    final create = find.byKey(const ValueKey('sada-nav-create'));
    final startDock = tester.getRect(dock);
    final startPill = tester.getRect(pill);
    await tester.tap(target);
    await tester.pump();
    expect(tester.getRect(dock), startDock);
    expect(tester.getRect(pill), startPill);
    expect(create.hitTestable(), findsNothing);

    await tester.pump(const Duration(milliseconds: 45));
    final duringDock = tester.getSize(dock).width;
    final duringPill = tester.getCenter(pill).dx;
    await tester.pumpAndSettle();
    expect(duringDock, greaterThan(startDock.width));
    expect(duringDock, lessThan(tester.getSize(dock).width));
    expect(duringPill, greaterThan(startPill.center.dx));
    expect(duringPill, lessThan(tester.getCenter(pill).dx));
    expect(create, findsNothing);
    expect(tester.getCenter(pill).dx, closeTo(tester.getCenter(target).dx, .1));
    expect(tester.takeException(), isNull);
  });

  for (final (rtl, reduceMotion) in [
    (false, false),
    (true, false),
    (false, true),
  ]) {
    testWidgets(
      'selection pill travels or snaps: RTL=$rtl reduce=$reduceMotion',
      (tester) async {
        viewport(tester, 440);
        await tester.pumpWidget(
          app(
            select: (_) {},
            create: () {},
            rtl: rtl,
            reduceMotion: reduceMotion,
          ),
        );
        final pill = find.byKey(const ValueKey('sada-nav-selection-pill'));
        final target = find.byKey(const ValueKey('sada-nav-destination-2'));
        final start = tester.getCenter(pill).dx;
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 45));
        final during = tester.getCenter(pill).dx;
        await tester.pumpAndSettle();
        final end = tester.getCenter(pill).dx;
        expect(end, closeTo(tester.getCenter(target).dx, 0.1));
        if (reduceMotion) {
          expect(during, end);
        } else {
          expect(during, rtl ? lessThan(start) : greaterThan(start));
          expect(during, rtl ? greaterThan(end) : lessThan(end));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final (rtl, reduceMotion) in [
    (false, false),
    (true, false),
    (false, true),
  ]) {
    testWidgets(
      'pill tracks individual drag frames: RTL=$rtl reduce=$reduceMotion',
      (tester) async {
        viewport(tester, 440);
        final selected = <int>[];
        await tester.pumpWidget(
          app(
            select: selected.add,
            create: () {},
            rtl: rtl,
            reduceMotion: reduceMotion,
          ),
        );
        final pill = find.byKey(const ValueKey('sada-nav-selection-pill'));
        final active = find.byKey(const ValueKey('sada-nav-destination-0'));
        final next = find.byKey(const ValueKey('sada-nav-destination-1'));
        final original = tester.getCenter(pill);
        final originalActiveBounds = tester.getRect(active);
        final sign = rtl ? -1.0 : 1.0;
        final gesture = await tester.startGesture(original);
        await gesture.moveBy(Offset(sign * 28, 0));
        await tester.pump();
        expect(
          tester.getCenter(pill).dx,
          closeTo(original.dx + (reduceMotion ? 0 : sign * 28), 1),
        );
        // A tiny adjustment within the same tab still moves the indicator.
        await gesture.moveBy(Offset(sign * 9, 0));
        await tester.pump();
        expect(
          tester.getCenter(pill).dx,
          closeTo(original.dx + (reduceMotion ? 0 : sign * 37), 1),
        );
        expect(tester.getRect(active), originalActiveBounds);
        expect(selected, isEmpty);

        await gesture.moveTo(tester.getCenter(next));
        await tester.pump();
        expect(selected, isEmpty);
        final beforeRelease = tester.getCenter(pill).dx;
        await gesture.up();
        await tester.pump();
        expect(selected, [1]);
        if (!reduceMotion) {
          expect(tester.getCenter(pill).dx, closeTo(beforeRelease, 1));
        }
        await tester.pumpAndSettle();
        expect(
          tester.getCenter(pill).dx,
          closeTo(tester.getCenter(next).dx, .1),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('off-dock drag glides back even if the pointer re-enters', (
    tester,
  ) async {
    viewport(tester, 440);
    final selected = <int>[];
    await tester.pumpWidget(app(select: selected.add, create: () {}));
    final pill = find.byKey(const ValueKey('sada-nav-selection-pill'));
    final original = tester.getCenter(pill);
    final next = find.byKey(const ValueKey('sada-nav-destination-1'));
    final gesture = await tester.startGesture(original);
    await gesture.moveTo(tester.getCenter(next));
    await tester.pump();
    expect(tester.getCenter(pill).dx, greaterThan(original.dx));
    await gesture.moveBy(const Offset(5, -70));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(next));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(pill), original);
    expect(selected, isEmpty);
  });

  testWidgets('Create changes shape on press without moving its target', (
    tester,
  ) async {
    viewport(tester, 400);
    var created = 0;
    await tester.pumpWidget(app(select: (_) {}, create: () => created++));
    final create = find.byKey(const ValueKey('sada-nav-create'));
    final rect = tester.getRect(create);
    final style = tester.widget<IconButton>(create).style!;
    expect(style.shape!.resolve({}), SadaExpressiveNavigation.createShape);
    expect(style.shape!.resolve({WidgetState.pressed}), SadaShapes.large);
    final down = await tester.startGesture(rect.center);
    await tester.pump(SadaMotion.fast);
    expect(tester.getRect(create), rect);
    expect(created, 0);
    await down.cancel();
    await tester.pumpAndSettle();
    expect(created, 0);
  });

  testWidgets('re-tapping the selected tab does not call onSelect', (
    tester,
  ) async {
    viewport(tester, 400);
    final selected = <int>[];
    await tester.pumpWidget(app(select: selected.add, create: () {}));
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-0')));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
  });

  testWidgets(
    'horizontal capsule drag commits on release and cancels off-bar',
    (tester) async {
      viewport(tester, 400);
      final selected = <int>[];
      await tester.pumpWidget(app(select: selected.add, create: () {}));
      final capsule = find.byKey(const ValueKey('sada-nav-capsule'));
      final rect = tester.getRect(capsule);

      // Drag vertically off the bar -> cancels without switching.
      final cancelGesture = await tester.startGesture(
        Offset(rect.left + 40, rect.center.dy),
      );
      await cancelGesture.moveBy(const Offset(40, -90));
      await tester.pump();
      await cancelGesture.up();
      await tester.pumpAndSettle();
      expect(selected, isEmpty);

      // Deliberate horizontal drag from tab 0 to the far right -> commits last tab.
      final dragGesture = await tester.startGesture(
        Offset(rect.left + 30, rect.center.dy),
      );
      await dragGesture.moveBy(const Offset(60, 0));
      await tester.pump();
      await dragGesture.moveTo(Offset(rect.right - 25, rect.center.dy));
      await tester.pump();
      // Should NOT commit until release.
      expect(selected, isEmpty);
      await dragGesture.up();
      await tester.pumpAndSettle();
      expect(selected, [3]);
    },
  );

  testWidgets('quick flick moves one adjacent tab and never wraps', (
    tester,
  ) async {
    viewport(tester, 400);
    final selected = <int>[];
    await tester.pumpWidget(app(select: selected.add, create: () {}));
    final tab0 = find.byKey(const ValueKey('sada-nav-destination-0'));

    // Use real frame-spaced samples. The generic fling helper packs 50
    // samples into a short path, below the SDK's minimum tracked fling span.
    Future<void> flick(double step) async {
      final gesture = await tester.startGesture(tester.getCenter(tab0));
      for (var i = 1; i <= 4; i++) {
        await gesture.moveBy(
          Offset(step, 0),
          timeStamp: Duration(milliseconds: 8 * i),
        );
      }
      await gesture.up(timeStamp: const Duration(milliseconds: 33));
    }

    // At tab 0, flicking left must NOT wrap to tab 3.
    await flick(-10);
    await tester.pumpAndSettle();
    expect(selected, isEmpty);

    // A genuine fling advances one tab even before crossing the wide pill.
    await flick(10);
    await tester.pumpAndSettle();
    expect(selected, [1]);
  });

  testWidgets('RTL capsule drag mirrors visual tab order', (tester) async {
    viewport(tester, 400);
    final selected = <int>[];
    await tester.pumpWidget(
      app(select: selected.add, create: () {}, rtl: true),
    );
    final capsule = find.byKey(const ValueKey('sada-nav-capsule'));
    final rect = tester.getRect(capsule);

    // In RTL, tab 0 is on the right and tab 3 is on the left.
    final dragGesture = await tester.startGesture(
      Offset(rect.right - 30, rect.center.dy),
    );
    await dragGesture.moveBy(const Offset(-60, 0));
    await tester.pump();
    await dragGesture.moveTo(Offset(rect.left + 25, rect.center.dy));
    await tester.pump();
    await dragGesture.up();
    await tester.pumpAndSettle();
    expect(selected, [3]);
  });
}

class _NavFixture extends StatefulWidget {
  const _NavFixture({
    required this.rtl,
    required this.onSelect,
    required this.onCreate,
    required this.hideCreateOnThird,
  });
  final bool rtl;
  final bool hideCreateOnThird;
  final ValueChanged<int> onSelect;
  final VoidCallback onCreate;

  @override
  State<_NavFixture> createState() => _NavFixtureState();
}

class _NavFixtureState extends State<_NavFixture> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final names = widget.rtl
        ? ['الغرف', 'الأشخاص', 'التنبيهات', 'الملف الشخصي']
        : ['Rooms', 'People', 'Alerts', 'Profile'];
    return SadaExpressiveNavigation(
      selectedIndex: index,
      showCreate: !widget.hideCreateOnThird || index != 2,
      destinations: [
        for (var i = 0; i < names.length; i++)
          (
            label: names[i],
            hint: i == 2 ? '3 unread alerts' : null,
            icon: const Icon(Icons.circle_outlined),
            selectedIcon: const Icon(Icons.circle),
          ),
      ],
      onSelect: (value) {
        setState(() => index = value);
        widget.onSelect(value);
      },
      createLabel: 'Create room',
      onCreate: widget.onCreate,
    );
  }
}
