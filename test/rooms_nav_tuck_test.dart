import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/rooms_nav_tuck_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/rooms_screen.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Widget _harness({
  required Widget child,
  bool accessibleNavigation = false,
  bool disableAnimations = false,
  TextDirection direction = TextDirection.ltr,
  Size size = const Size(412, 840),
}) => ProviderScope(
  child: MaterialApp(
    theme: SadaTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        accessibleNavigation: accessibleNavigation,
        disableAnimations: disableAnimations,
      ),
      child: Directionality(textDirection: direction, child: child),
    ),
  ),
);

void main() {
  testWidgets('preview room cards adapt to the same grid as signed-in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _harness(child: const RoomsScreen(), size: const Size(800, 900)),
    );
    await tester.pumpAndSettle();
    final cards = find.byType(RoomDiscoveryCard);
    expect(
      tester.getTopLeft(cards.at(0)).dy,
      tester.getTopLeft(cards.at(1)).dy,
    );
    expect(
      tester.getTopLeft(cards.at(1)).dx,
      greaterThan(tester.getTopLeft(cards.at(0)).dx),
    );

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(
      _harness(child: const RoomsScreen(), size: const Size(390, 844)),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(cards.at(1)).dy,
      greaterThan(tester.getTopLeft(cards.at(0)).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'scroll-aware Rooms navigation tucks after 56px down and reveals after 20px up',
    (tester) async {
      await tester.pumpWidget(_harness(child: const RoomsScreen()));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(RoomsScreen)),
      );
      expect(container.read(roomsNavTuckProvider), isFalse);

      // Small downward drag (< 56px) does not tuck.
      await tester.drag(find.byType(ListView), const Offset(0, -35));
      await tester.pumpAndSettle();
      expect(container.read(roomsNavTuckProvider), isFalse);

      // Continuing downward past 56px tucks.
      await tester.drag(find.byType(ListView), const Offset(0, -90));
      await tester.pumpAndSettle();
      expect(container.read(roomsNavTuckProvider), isTrue);

      // Tiny upward drag (< 20px) does not flicker back open.
      await tester.drag(find.byType(ListView), const Offset(0, 10));
      await tester.pumpAndSettle();
      expect(container.read(roomsNavTuckProvider), isTrue);

      // Intentional upward drag (>= 20px) reveals without needing top of list.
      await tester.drag(find.byType(ListView), const Offset(0, 50));
      await tester.pumpAndSettle();
      expect(container.read(roomsNavTuckProvider), isFalse);
    },
  );

  testWidgets(
    'tucking keeps Create (+) stationary and disables invisible capsule taps',
    (tester) async {
      await tester.pumpWidget(
        _harness(
          child: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: SadaExpressiveNavigation(
                capsuleTucked: ref.watch(roomsNavTuckProvider),
                selectedIndex: 0,
                onSelect: (_) {},
                createLabel: 'Create room',
                onCreate: () {},
                destinations: const [
                  (
                    icon: Icon(Icons.graphic_eq),
                    selectedIcon: Icon(Icons.graphic_eq),
                    label: 'Rooms',
                    hint: null,
                  ),
                  (
                    icon: Icon(Icons.people_outline),
                    selectedIcon: Icon(Icons.people),
                    label: 'People',
                    hint: null,
                  ),
                  (
                    icon: Icon(Icons.chat_bubble_outline),
                    selectedIcon: Icon(Icons.chat_bubble),
                    label: 'Chats',
                    hint: null,
                  ),
                  (
                    icon: Icon(Icons.notifications_none),
                    selectedIcon: Icon(Icons.notifications),
                    label: 'Alerts',
                    hint: null,
                  ),
                  (
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profile',
                    hint: null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final createFinder = find.byKey(const ValueKey('sada-nav-create'));
      final beforeRect = tester.getRect(createFinder);

      final container = ProviderScope.containerOf(tester.element(createFinder));
      container.read(roomsNavTuckProvider.notifier).tuck();
      await tester.pumpAndSettle();

      // Create (+) stays in the exact same position and size.
      expect(tester.getRect(createFinder), beforeRect);

      // Tucked capsule ignores pointer events (no invisible tap targets).
      final ignore = tester.widget<IgnorePointer>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('sada-nav-capsule')),
              matching: find.byType(IgnorePointer),
            )
            .first,
      );
      expect(ignore.ignoring, isTrue);

      final opacity = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.byKey(const ValueKey('sada-nav-capsule')),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(opacity.opacity, 0);
    },
  );

  testWidgets('accessibleNavigation keeps capsule visible even when tucked', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        accessibleNavigation: true,
        child: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: SadaExpressiveNavigation(
            capsuleTucked: true,
            selectedIndex: 0,
            onSelect: (_) {},
            createLabel: 'Create room',
            onCreate: () {},
            destinations: const [
              (
                icon: Icon(Icons.graphic_eq),
                selectedIcon: Icon(Icons.graphic_eq),
                label: 'Rooms',
                hint: null,
              ),
              (
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'People',
                hint: null,
              ),
              (
                icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble),
                label: 'Chats',
                hint: null,
              ),
              (
                icon: Icon(Icons.notifications_none),
                selectedIcon: Icon(Icons.notifications),
                label: 'Alerts',
                hint: null,
              ),
              (
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
                hint: null,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(const ValueKey('sada-nav-capsule')),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(opacity.opacity, 1);
  });

  testWidgets('Reduce Motion switches capsule tuck state immediately', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        disableAnimations: true,
        child: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: SadaExpressiveNavigation(
            capsuleTucked: true,
            selectedIndex: 0,
            onSelect: (_) {},
            createLabel: 'Create room',
            onCreate: () {},
            destinations: const [
              (
                icon: Icon(Icons.graphic_eq),
                selectedIcon: Icon(Icons.graphic_eq),
                label: 'Rooms',
                hint: null,
              ),
              (
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'People',
                hint: null,
              ),
              (
                icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble),
                label: 'Chats',
                hint: null,
              ),
              (
                icon: Icon(Icons.notifications_none),
                selectedIcon: Icon(Icons.notifications),
                label: 'Alerts',
                hint: null,
              ),
              (
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
                hint: null,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final slide = tester.widget<AnimatedSlide>(
      find.ancestor(
        of: find.byKey(const ValueKey('sada-nav-capsule')),
        matching: find.byType(AnimatedSlide),
      ),
    );
    expect(slide.duration, Duration.zero);
  });
}
