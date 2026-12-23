import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_recipient_row.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/daily_conversation_card.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/message_bubble.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';

void main() {
  testWidgets('starter opens room discovery', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.namesRoute == true &&
            widget.properties.label == 'Rooms',
      ),
      findsOneWidget,
    );
    expect(find.text('Happening now'), findsOneWidget);
    expect(find.text('English practice'), findsOneWidget);
  });
  testWidgets('navigation exposes all five destinations', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    final dock = find.byType(SadaPlatformNavigation);
    expect(find.byKey(const ValueKey('sada-material-tabs')), findsOneWidget);
    expect(find.byKey(const ValueKey('sada-nav-create')), findsOneWidget);
    for (final index in [1, 2, 3, 4, 0]) {
      await tester.tap(find.byKey(ValueKey('sada-nav-destination-$index')));
      await tester.pumpAndSettle();
      expect(tester.widget<SadaPlatformNavigation>(dock).selectedIndex, index);
      expect(
        find.byKey(const ValueKey('sada-nav-create')),
        index == 0 ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('long press in Chats opens the same local menu as More actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-2')));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('preview-chat-row-chadia'));
    final name = find.descendant(of: row, matching: find.text('Chadia'));
    await tester.longPress(name);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MenuItemButton, 'Mute'), findsOneWidget);
    expect(find.widgetWithText(MenuItemButton, 'Archive'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-inbox-search')), findsOneWidget);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Mute'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: row, matching: find.byTooltip('More actions')),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MenuItemButton, 'Unmute'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(name);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-inbox-search')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo uses one compose action and keeps unread count in dock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-2')));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('New chat'), findsNothing);
    final fab = find.byKey(const ValueKey('chat-compose-action'));
    expect(find.byTooltip('New chat'), findsOneWidget);
    expect(tester.widget<FloatingActionButton>(fab).tooltip, 'New chat');
    expect(tester.getCenter(fab).dx, greaterThan(195));
    expect(
      tester.getBottomLeft(fab).dy,
      lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
    final search = find.byKey(const ValueKey('chat-inbox-search'));
    final all = find.byKey(const ValueKey('chat-inbox-tab-0'));
    expect(
      tester.getBottomLeft(search).dy,
      lessThan(tester.getTopLeft(all).dy),
    );
    expect(find.textContaining('unread messages'), findsNothing);
    expect(find.text('Chadia'), findsOneWidget);
    expect(find.text('Negan'), findsOneWidget);
    await tester.enterText(search, 'Chadia');
    await tester.pumpAndSettle();
    expect(find.text('Negan'), findsNothing);
    await tester.tap(fab);
    await tester.pumpAndSettle();
    expect(find.text('New chat'), findsOneWidget);
    expect(find.byTooltip('New chat'), findsNothing);
    expect(fab, findsNothing);
    expect(find.text('Recent chats'), findsOneWidget);
    expect(find.text('@chadia'), findsOneWidget);
    final chadia = find.widgetWithText(ChatRecipientRow, 'Chadia');
    expect(tester.widget<ChatRecipientRow>(chadia).recent, isTrue);
    final decoration = tester.widget<TextField>(search).decoration!;
    expect(
      decoration.focusedBorder!.borderSide.color,
      tester.element(search).colors.primary,
    );
    expect(find.textContaining('Salut !'), findsNothing);
    await tester.enterText(search, '@lina');
    await tester.pumpAndSettle();
    expect(find.text('Recent chats'), findsNothing);
    expect(find.widgetWithText(ListTile, '@lina'), findsOneWidget);
    final lina = find.widgetWithText(ChatRecipientRow, 'Lina');
    expect(tester.widget<ChatRecipientRow>(lina).recent, isFalse);
    expect(find.text('@chadia'), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Recent chats'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.widget<SearchBar>(search).controller!.text, 'Chadia');
    expect(find.text('Negan'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-3')));
    await tester.pumpAndSettle();
    expect(find.text('2 Unread'), findsNothing);
    expect(find.text('Unread 2'), findsNothing);
    expect(find.text('Unread'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile proficiency opens a sheet and saves the selected level',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sada-nav-destination-4')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      final level = find.byKey(const ValueKey('profile-level-en'));
      await tester.ensureVisible(level);
      await tester.tap(level);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Advanced'), findsOneWidget);
      expect(find.text('I’m learning'), findsNWidgets(2));
      expect(find.text('Beginner'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'preview room setup preserves settings and supports minimize and return',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
      await tester.pumpAndSettle();
      expect(find.text('Create room'), findsNothing);
      final create = find.byKey(const ValueKey('sada-nav-create'));
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(find.text('Open room'));
      await tester.pumpAndSettle();
      expect(find.text('Add a room title.'), findsOneWidget);
      final title = find.byKey(const ValueKey('create-room-title'));
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Weekend practice');
      final settings = find.byKey(
        const ValueKey('create-room-settings-toggle'),
      );
      await tester.ensureVisible(settings);
      await tester.tap(settings);
      await tester.pumpAndSettle();
      final topic = find.byKey(
        const ValueKey('create-room-topic-Travel & culture'),
      );
      await tester.ensureVisible(topic);
      await tester.tap(topic);
      await tester.pumpAndSettle();
      final ten = find.byKey(const ValueKey('create-room-seat-10'));
      await tester.ensureVisible(ten);
      await tester.tap(ten);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open room'));
      await tester.pumpAndSettle();
      expect(find.text('Travel & culture'), findsOneWidget);
      expect(find.text('On stage · 1/10'), findsOneWidget);
      await tester.tap(find.byTooltip('Minimize room'));
      await tester.pumpAndSettle();

      final bar = find.byKey(const ValueKey('preview-room-return-bar'));
      expect(bar, findsOneWidget);
      Finder inBar(Finder finder) => find.descendant(of: bar, matching: finder);
      await tester.tap(inBar(find.byTooltip('Unmute')));
      await tester.pumpAndSettle();
      expect(inBar(find.byTooltip('Mute')), findsOneWidget);
      expect(find.byTooltip('Minimize room'), findsNothing);

      await tester.tap(inBar(find.text('Weekend practice')));
      await tester.pumpAndSettle();
      expect(find.text('On stage · 1/10'), findsOneWidget);
      await tester.tap(find.byTooltip('Minimize room'));
      await tester.pumpAndSettle();
      await tester.tap(inBar(find.byTooltip('Leave room')));
      await tester.pumpAndSettle();
      expect(find.text('Leave this room?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(bar, findsOneWidget);
      await tester.tap(inBar(find.byTooltip('Leave room')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(bar, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('switching preview rooms requires confirmation', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join room').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Minimize room'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sada-nav-create')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('create-room-title')),
      'A new preview room',
    );
    final submit = find.text('Leave and create');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Leave this room?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('A new preview room'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit.last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Minimize room'), findsOneWidget);
    expect(find.text('A new preview room'), findsOneWidget);
    expect(find.text('On stage · 1/8'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'preview room gives speakers and audience one clear entry point',
    (tester) async {
      tester.view.physicalSize = const Size(390, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
      await tester.pumpAndSettle();
      final join = find.text('Join room').first;
      await tester.ensureVisible(join);
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(find.text('English practice'), findsOneWidget);
      expect(find.text('French'), findsNothing);
      expect(find.text('Just chatting'), findsNothing);
      expect(find.text('Room comments'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.textContaining('Demo preview'),
        ),
        findsNothing,
      );
      expect(find.text('Demo preview'), findsOneWidget);
      expect(find.text('Demo mode · no server connection'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('room-listener-count')),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Text &&
                widget.semanticsLabel?.endsWith(': 15') == true,
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Listening · 15'), findsNothing);
      expect(
        find.byKey(const ValueKey('preview-toggle-speakers')),
        findsNothing,
      );
      expect(find.text('On stage · 8/8'), findsOneWidget);
      expect(find.text('Lina').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('View all listeners'));
      await tester.pumpAndSettle();
      expect(find.text('Negan'), findsWidgets);
      await tester.tapAt(const Offset(8, 44));
      await tester.pumpAndSettle();

      final leave = find.byKey(const ValueKey('preview-guest-menu'));
      await tester.tap(leave);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to audience'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Raise hand'), findsOneWidget);
      expect(find.byTooltip('Unmute'), findsNothing);
      await tester.tap(find.byTooltip('Raise hand'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Lower hand'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('preview room comments stay usable above the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    final joinEnglish = find.byWidgetPredicate(
      (widget) =>
          widget is Text && widget.semanticsLabel == 'Join English practice',
    );
    await tester.scrollUntilVisible(
      joinEnglish,
      160,
      scrollable: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(joinEnglish);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Unmute'), findsOneWidget);
    await tester.tap(find.byTooltip('Unmute'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mute'), findsOneWidget);

    final input = find.byType(TextField);
    await tester.enterText(input, 'Hello from the preview');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    final stage = find.byKey(const ValueKey('preview-room-stage-summary'));
    expect(stage.hitTestable(), findsOneWidget);
    expect(find.textContaining('On stage · 8/8'), findsOneWidget);
    expect(find.byKey(const ValueKey('live-room-dock')), findsOneWidget);
    expect(find.byTooltip('Mute'), findsOneWidget);
    // The room header owns Leave rather than duplicating it in the dock.
    final menu = find.byKey(const ValueKey('preview-guest-menu'));
    expect(menu.hitTestable(), findsOneWidget);
    final send = find.byTooltip('Send comment');
    expect(tester.getRect(send).bottom, lessThanOrEqualTo(340));
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Hello from the preview', findRichText: true),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(input).controller?.text, '');

    await tester.enterText(input, 'Keep my draft');
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Minimize room'));
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('preview-room-return-bar'));
    final title = find.descendant(
      of: bar,
      matching: find.text('English practice'),
    );
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.text('Keep my draft'), findsOneWidget);
    expect(find.byTooltip('Mute'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo chat shares the composer and restores an unsent reply', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chadia'));
    await tester.pumpAndSettle();
    const original = 'Salut ! On pratique demain ?';
    final bubble = find.ancestor(
      of: find.text(original),
      matching: find.byType(MessageBubble),
    );
    final more = find.descendant(
      of: bubble,
      matching: find.byTooltip('More actions'),
    );
    // The action is centered on the complete bubble (text plus timestamp),
    // not only its text line. Its native hit target remains reachable.
    final surface = find
        .ancestor(of: find.text(original), matching: find.byType(Material))
        .first;
    expect(tester.getCenter(more).dy, closeTo(tester.getCenter(surface).dy, 1));
    expect(tester.getSize(more).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.longPress(find.text(original));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    final composer = find.byKey(const ValueKey('dm-composer'));
    await tester.enterText(composer, 'Oui, demain !');
    tester.view.viewInsets = const FakeViewPadding(bottom: 308);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const ValueKey('dm-send'))).bottom,
      lessThanOrEqualTo(332),
    );
    tester.view.resetViewInsets();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chadia'));
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsOneWidget);
    expect(
      tester.widget<TextField>(composer).controller?.text,
      'Oui, demain !',
    );
    await tester.tap(find.byKey(const ValueKey('dm-send')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(composer).controller?.text, '');
    expect(find.text('Oui, demain !'), findsOneWidget);
    expect(find.text(original), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('navigation adapts at the app rail width breakpoint', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(699, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(SadaPlatformNavigation), findsOneWidget);

    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(SadaPlatformNavigation), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rooms shell adapts across compact medium and expanded windows', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final cases = [
      (const Size(320, 568), 1.0, const Locale('en'), ThemeMode.light),
      (const Size(360, 640), 1.5, const Locale('fr'), ThemeMode.dark),
      (const Size(390, 844), 2.0, const Locale('ar'), ThemeMode.dark),
      (const Size(844, 390), 1.0, const Locale('en'), ThemeMode.light),
      (const Size(768, 1024), 1.5, const Locale('ar'), ThemeMode.dark),
      (const Size(1024, 768), 2.0, const Locale('en'), ThemeMode.light),
    ];

    for (final (size, textScale, locale, theme) in cases) {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      final container = ProviderContainer();
      container.read(localeProvider.notifier).select(locale);
      container.read(themeProvider.notifier).select(theme);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SadaApp.preview(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(DailyConversationCard),
        findsOneWidget,
        reason: '$size, $locale',
      );
      expect(find.byType(AppBar), findsNothing, reason: '$size, $locale');
      final scaledTextSize = MediaQuery.textScalerOf(
        tester.element(find.byType(DailyConversationCard)),
      ).scale(16);
      expect(scaledTextSize, greaterThanOrEqualTo(16));
      if (textScale > 1) expect(scaledTextSize, greaterThan(16));
      expect(tester.takeException(), isNull, reason: '$size, $locale');

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    }
  });

  testWidgets('MaterialApp selects the configured high contrast theme', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        darkTheme: SadaTheme.dark,
        highContrastTheme: SadaTheme.highContrastLight,
        highContrastDarkTheme: SadaTheme.highContrastDark,
        home: const Scaffold(body: Text('High contrast')),
      ),
    );

    final context = tester.element(find.text('High contrast'));
    expect(
      Theme.of(context).colorScheme.outline,
      SadaTheme.highContrastLight.colorScheme.outline,
    );
  });

  testWidgets('Arabic direction and dark theme apply to app', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('ar'));
    container.read(themeProvider.notifier).select(ThemeMode.dark);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SadaApp.preview(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(DailyConversationCard));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
    final banner = tester.widget<DailyConversationCard>(
      find.byType(DailyConversationCard),
    );
    expect(
      tester.widget<Text>(find.text(banner.prompt.topic)).textDirection,
      TextDirection.ltr,
    );
    expect(tester.takeException(), isNull);
  });
  test('Ocean and Coral theme uses designated semantic colors', () {
    expect(SadaTheme.light.colorScheme.primary, const Color(0xff005c66));
    expect(SadaTheme.dark.colorScheme.primary, const Color(0xff9aeaf5));
    expect(
      SadaTheme.light.colorScheme.secondaryContainer,
      const Color(0xffffe1d9),
    );
  });
}
