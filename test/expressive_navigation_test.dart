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

    await tester.tap(destination(1));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(destination(3));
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

  testWidgets('horizontal capsule drag commits on release and cancels off-bar', (
    tester,
  ) async {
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
  });

  testWidgets('quick flick moves one adjacent tab and never wraps', (
    tester,
  ) async {
    viewport(tester, 400);
    final selected = <int>[];
    await tester.pumpWidget(app(select: selected.add, create: () {}));
    final tab0 = find.byKey(const ValueKey('sada-nav-destination-0'));

    // At tab 0, flicking left must NOT wrap to tab 3.
    await tester.fling(tab0, const Offset(-40, 0), 800);
    await tester.pumpAndSettle();
    expect(selected, isEmpty);

    // Flicking right moves from tab 0 to tab 1.
    await tester.fling(tab0, const Offset(40, 0), 800);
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
  });
  final bool rtl;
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
