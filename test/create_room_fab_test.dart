import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/rooms_screen.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';

void main() {
  testWidgets(
    'Rooms FAB stays clear of the list and navigation while scrolling',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);

      await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
      await tester.pumpAndSettle();
      final fab = find.byType(FloatingActionButton);
      final list = find.descendant(
        of: find.byType(RoomsScreen),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
        ),
      );
      final bar = find.byType(NavigationBar);
      expect(fab, findsOneWidget);
      expect(find.byTooltip('Create room'), findsOneWidget);
      final position = tester.getRect(fab);
      expect(position.center.dx, greaterThan(195));
      expect(position.bottom, lessThan(tester.getRect(bar).top));
      expect(tester.getRect(list).bottom, lessThanOrEqualTo(position.top));

      await tester.drag(list, const Offset(0, -450));
      await tester.pumpAndSettle();
      expect(tester.getRect(fab), position);
      expect(find.text('Join room').hitTestable(), findsWidgets);
      await tester.tap(fab);
      await tester.pumpAndSettle();
      expect(find.text('Open room'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(fab, findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      expect(fab, findsNothing);
      await tester.tap(find.text('Rooms'));
      await tester.pumpAndSettle();
      expect(tester.getRect(fab), position);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SadaApp)),
      );
      container.read(localeProvider.notifier).select(const Locale('ar'));
      await tester.pumpAndSettle();
      expect(tester.getRect(fab).center.dx, lessThan(195));
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
