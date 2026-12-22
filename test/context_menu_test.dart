import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('shared menu invokes only the selected action', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SadaContextMenu(
              tooltip: 'Example actions',
              items: [
                SadaMenuAction(
                  label: 'Edit',
                  icon: Icons.edit_outlined,
                  onPressed: () => calls.add('edit'),
                ),
                const SadaMenuAction(
                  label: 'Share',
                  icon: Icons.share_outlined,
                  onPressed: null,
                ),
                SadaMenuAction(
                  label: 'Remove',
                  icon: Icons.delete_outline,
                  onPressed: () => calls.add('remove'),
                  destructive: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Example actions'));
    await tester.pump();
    expect(
      find.widgetWithText(MenuItemButton, 'Edit').hitTestable(),
      findsOneWidget,
    );
    expect(
      tester.widget<MenuAnchor>(find.byType(MenuAnchor)).animated,
      isFalse,
    );
    expect(calls, isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
    expect(find.byTooltip('Example actions'), findsOneWidget);
    expect(calls, isEmpty);
    await tester.tap(find.byTooltip('Example actions'));
    await tester.pumpAndSettle();
    final menu = tester.widget<MenuAnchor>(find.byType(MenuAnchor));
    expect(menu.style!.shape!.resolve({}), SadaMenuAppearance.shape);
    expect(menu.style!.elevation!.resolve({}), SadaMenuAppearance.elevation);
    expect(find.byType(SadaMenuLabel), findsNWidgets(3));
    final share = find.widgetWithText(MenuItemButton, 'Share');
    expect(tester.widget<MenuItemButton>(share).onPressed, isNull);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Edit'));
    await tester.pumpAndSettle();
    expect(calls, ['edit']);
    expect(share, findsNothing);
  });

  testWidgets('shared menu cannot open without actions', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SadaContextMenu(items: [])),
      ),
    );
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });

  testWidgets(
    'iOS menu has a native press target and closes when actions become unavailable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final enabled = ValueNotifier(true);
      addTearDown(enabled.dispose);
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.highContrastDark.copyWith(
            platform: TargetPlatform.iOS,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: enabled,
                builder: (context, value, _) => SadaContextMenu(
                  tooltip: 'إجراءات',
                  enabled: value,
                  items: [
                    SadaMenuAction(
                      label: 'نقل إلى الجمهور',
                      icon: Icons.arrow_downward,
                      onPressed: () => calls++,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final trigger = find.byType(CupertinoButton);
      expect(tester.getSize(trigger).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      final item = find.widgetWithText(MenuItemButton, 'نقل إلى الجمهور');
      expect(item.hitTestable(), findsOneWidget);
      expect(tester.getSize(item).height, greaterThanOrEqualTo(48));
      enabled.value = false;
      await tester.pumpAndSettle();
      expect(item, findsNothing);
      expect(tester.widget<CupertinoButton>(trigger).onPressed, isNull);
      expect(calls, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
