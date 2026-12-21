import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/screens/settings_screen.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/edit_profile_screen.dart';

void main() {
  final configurations = [
    (const Size(320, 640), const Locale('ar'), 2.0, ThemeMode.dark),
    (const Size(390, 844), const Locale('fr'), 1.5, ThemeMode.light),
    (const Size(740, 390), const Locale('ar'), 1.8, ThemeMode.dark),
    (const Size(1024, 768), const Locale('en'), 2.0, ThemeMode.light),
  ];

  for (final (size, locale, scale, theme) in configurations) {
    testWidgets(
      'all preview destinations and setup at $size / $locale / $scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(themeProvider.notifier).select(theme);
        container.read(localeProvider.notifier).select(locale);
        final router = container.read(routerProvider);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const SadaApp.preview(),
          ),
        );
        await tester.pumpAndSettle();

        final labels = tester.element(find.byType(Scaffold).first).l;
        if (size.width == 320) {
          final short = find.byKey(const ValueKey('sada-nav-short'));
          expect(short, findsOneWidget);
          for (var i = 0; i < 5; i++) {
            final tab = find.byKey(ValueKey('sada-nav-destination-$i'));
            expect(tester.getSize(tab).width, greaterThanOrEqualTo(48));
            expect(tester.getSize(tab).height, greaterThanOrEqualTo(48));
          }
          final badges = tester.widgetList<Badge>(
            find.descendant(of: short, matching: find.byType(Badge)),
          );
          expect(badges.length, 2);
          expect(badges.every((badge) => badge.label == null), isTrue);
        }
        final paths = ['/rooms', '/people', '/chats', '/alerts', '/profile'];
        final names = [
          labels.rooms,
          labels.people,
          labels.chats,
          labels.alerts,
          labels.profile,
        ];
        for (final (index, path) in paths.indexed) {
          final rail = find.byType(NavigationRail);
          final target = rail.evaluate().isEmpty
              ? find.byKey(ValueKey('sada-nav-destination-$index'))
              : find.descendant(of: rail, matching: find.text(names[index]));
          expect(target, findsOneWidget);
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, path);
          expect(tester.takeException(), isNull, reason: path);
        }
        final handle = find.text('@jilali');
        expect(tester.widget<Text>(handle).textDirection, TextDirection.ltr);
        await tester.tap(find.byTooltip(labels.settings));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'settings');
        for (final section in [
          SettingsCategory.appearance,
          SettingsCategory.privacy,
        ]) {
          final row = find.byKey(ValueKey('settings-category-${section.name}'));
          await tester.ensureVisible(row);
          await tester.tap(row);
          await tester.pumpAndSettle();
          expect(
            tester.widget<SettingsScreen>(find.byType(SettingsScreen)).category,
            section,
          );
          expect(tester.takeException(), isNull);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        final edit = find.widgetWithText(FilledButton, labels.editProfile);
        await tester.ensureVisible(edit);
        await tester.pumpAndSettle();
        await tester.tap(edit);
        await tester.pumpAndSettle();
        expect(find.byType(EditProfileScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'edit profile');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        final roomsTab = size.width < 700
            ? find.byKey(const ValueKey('sada-nav-destination-0'))
            : find.descendant(
                of: find.byType(NavigationRail),
                matching: find.text(labels.rooms),
              );
        await tester.ensureVisible(roomsTab);
        await tester.tap(roomsTab);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/rooms');
        final create = find.byTooltip(labels.createRoom);
        await tester.ensureVisible(create);
        await tester.tap(create);
        await tester.pumpAndSettle();
        final title = find.byKey(const ValueKey('create-room-title'));
        expect(title, findsOneWidget);
        await tester.ensureVisible(title);
        await tester.enterText(title, 'Weekend practice');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'create room');
      },
    );
  }
}
