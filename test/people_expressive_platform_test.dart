import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoButton,
        CupertinoSheetRoute,
        CupertinoSlidingSegmentedControl,
        CupertinoTextField;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_open_button.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_browse_header.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/live_notifications_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'iOS mode, search and filter sheet preserve draft and commit only on Apply',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) => MaterialApp.router(
              theme: SadaTheme.build(
                Brightness.light,
                platform: TargetPlatform.iOS,
              ),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: ref.watch(routerProvider),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sada-nav-destination-1')));
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('people-search'));
      final control = find.byType(CupertinoSlidingSegmentedControl<String>);
      final forYou = find.byKey(const ValueKey('people-mode-0'));
      final explore = find.byKey(const ValueKey('people-mode-1'));
      expect(control, findsOneWidget);
      expect(tester.getSize(forYou).height, greaterThanOrEqualTo(14));
      expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
      expect(
        tester.widget<CupertinoTextField>(search).textInputAction,
        TextInputAction.search,
      );
      await tester.enterText(search, 'Omar');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CupertinoSlidingSegmentedControl<String>>(control)
            .groupValue,
        'explore',
      );
      await tester.tap(forYou);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoTextField>(search).controller!.text,
        isEmpty,
      );
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoTextField>(search).controller!.text,
        'Omar',
      );
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoTextField>(search).controller!.text,
        isEmpty,
      );
      final trigger = find.byKey(const ValueKey('people-filter-trigger'));
      final sheet = find.byType(MemberDirectoryFilterSheet);
      final french = find.byKey(const ValueKey('people-filter-spoken-fr'));
      final english = find.byKey(const ValueKey('people-filter-learning-en'));
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(ModalRoute.of(tester.element(sheet)), isA<CupertinoSheetRoute>());
      await tester.tap(french);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(french).selected, isTrue);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(french).selected, isFalse);
      await tester.tap(french);
      await tester.tap(english);
      await tester.pumpAndSettle();
      expect(
        tester.widget<ChoiceChip>(english).selectedColor,
        SadaTheme.light.colorScheme.tertiaryContainer,
      );
      expect(
        tester.widget<ChoiceChip>(french).selectedColor,
        SadaTheme.light.colorScheme.primaryContainer,
      );
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(find.text('Chadia'), findsOneWidget);
      expect(find.text('Omar'), findsNothing);
      expect(find.byType(DmContactButton), findsWidgets);
      expect(
        find.descendant(
          of: find.byType(DmContactButton),
          matching: find.byType(CupertinoButton),
        ),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'large Arabic iOS header uses static native fallback, search and filter remain reachable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var selected = 'for-you';
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(
            Brightness.dark,
            platform: TargetPlatform.iOS,
            highContrast: true,
          ),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => PeopleBrowseHeader(
                view: selected,
                searchController: controller,
                spokenOptions: [(code: 'fr', label: 'الفرنسية')],
                learningOptions: const [],
                spokenLanguage: null,
                learningLanguage: null,
                onSearch: (_) {},
                onClearSearch: controller.clear,
                onSelectView: (value) => setState(() => selected = value),
                onOpenFilters: () {},
                onSelectSpokenLanguage: (_) {},
                onRemoveSpokenFilter: () {},
                onRemoveLearningFilter: () {},
              ),
            ),
          ),
        ),
      );
      final mode = find.byType(SegmentedButton<String>);
      expect(
        find.byType(CupertinoSlidingSegmentedControl<String>),
        findsNothing,
      );
      expect(
        tester.widget<SegmentedButton<String>>(mode).direction,
        Axis.vertical,
      );
      expect(
        tester.widget<SegmentedButton<String>>(mode).style?.animationDuration,
        Duration.zero,
      );
      expect(find.byType(CupertinoTextField), findsOneWidget);
      expect(
        find.byKey(const ValueKey('people-filter-trigger')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('people-mode-1')));
      await tester.pumpAndSettle();
      expect(selected, 'explore');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'short Arabic iOS with reduced motion keeps filter Apply and both roles reachable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      PeopleFiltersSelection? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(
            Brightness.dark,
            platform: TargetPlatform.iOS,
            highContrast: true,
          ),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  saved = await showPeopleFilters(
                    context,
                    spokenOptions: [(code: 'fr', label: 'الفرنسية')],
                    learningOptions: [(code: 'en', label: 'الإنجليزية')],
                    spokenLanguage: null,
                    learningLanguage: null,
                  );
                },
                child: const Text('Open filters'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open filters'));
      await tester.pumpAndSettle();
      final sheet = find.byType(MemberDirectoryFilterSheet);
      final strings = AppLocalizations.of(tester.element(sheet))!;
      final apply = find.text(strings.applyPeopleFilters);
      final english = find.byKey(const ValueKey('people-filter-learning-en'));
      await tester.ensureVisible(english);
      await tester.pumpAndSettle();
      await tester.tap(english);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(english).selected, isTrue);
      expect(apply.hitTestable(), findsOneWidget);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(saved?.learningLanguage, 'en');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'iOS notification preference sheet exposes one Close and adaptive switch',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var enabled = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(
            Brightness.light,
            platform: TargetPlatform.iOS,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showLiveNotificationsSurface(
                  context,
                  (_) => StatefulBuilder(
                    builder: (context, setState) => LiveNotificationsContent(
                      child: LiveNotificationToggle(
                        memberName: 'Chadia',
                        enabled: enabled,
                        onChanged: (value) => setState(() => enabled = value),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open alerts'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open alerts'));
      await tester.pumpAndSettle();
      final content = find.byType(LiveNotificationsContent);
      expect(
        ModalRoute.of(tester.element(content)),
        isA<CupertinoSheetRoute>(),
      );
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(enabled, isTrue);
      expect(find.text('Close'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(content, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Material contact actions use actual Expressive small sizing and distinct shape',
    (tester) async {
      var opens = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.highContrastDark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                DmContactButton(
                  name: 'Chadia',
                  greeting: true,
                  onPressed: () => opens++,
                ),
                DmContactButton(
                  name: 'Omar',
                  greeting: false,
                  onPressed: () => opens++,
                ),
              ],
            ),
          ),
        ),
      );
      final greeting = find.widgetWithText(FilledButton, 'Say hi');
      final message = find.widgetWithText(FilledButton, 'Message');
      expect(
        tester.widget<FilledButton>(greeting).style!.sizeVariant,
        ButtonSizeVariant.small,
      );
      expect(
        tester.widget<FilledButton>(greeting).style!.shapeVariant,
        ButtonShapeVariant.square,
      );
      expect(
        tester.widget<FilledButton>(message).style!.shapeVariant,
        ButtonShapeVariant.round,
      );
      expect(tester.getSize(greeting).height, greaterThanOrEqualTo(48));
      await tester.tap(greeting);
      await tester.tap(message);
      expect(opens, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
