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
