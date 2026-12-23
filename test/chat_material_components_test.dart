import 'package:sadafm_mobile/app/router.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoSheetRoute;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_inbox_controls.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_inbox_row.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/message_composer.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'native chat controls remain usable in narrow RTL large text on $platform',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final search = TextEditingController();
        final draft = TextEditingController();
        addTearDown(search.dispose);
        addTearDown(draft.dispose);
        var selected = 0;
        var searched = '';
        var opens = 0;
        var sends = 0;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: SadaTheme.build(
              Brightness.dark,
              platform: platform,
              highContrast: true,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  final l = AppLocalizations.of(context)!;
                  return ListView(
                    children: [
                      ChatInboxControls(
                        hint: l.searchChats,
                        controller: search,
                        onSearch: (value) => searched = value,
                        filters: [l.all, l.unread, l.requests, l.dmArchived],
                        selected: selected,
                        onSelect: (value) => setState(() => selected = value),
                      ),
                      ChatInboxRow(
                        name: 'Chadia',
                        preview: 'Hello there and welcome to the room',
                        request: true,
                        unread: true,
                        unreadCount: 3,
                        pinned: true,
                        muted: true,
                        time: DateTime(2026, 12, 22),
                        menuItems: [
                          SadaMenuAction(
                            icon: Icons.archive,
                            label: l.dmArchived,
                            onPressed: () {},
                          ),
                        ],
                        onTap: () => opens++,
                      ),
                      ChatComposerInput(
                        controller: draft,
                        hint: l.write,
                        maxLength: 500,
                        onSend: () => sends++,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SearchBar), findsOneWidget);
        expect(find.byType(ChoiceChip), findsNWidgets(4));
        expect(find.byType(ListTile), findsOneWidget);
        final filter = find.byKey(const ValueKey('chat-inbox-tab-1'));
        await tester.tap(filter);
        await tester.pumpAndSettle();
        expect(tester.widget<ChoiceChip>(filter).selected, isTrue);
        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const ValueKey('chat-inbox-tab-0')),
              )
              .selected,
          isFalse,
        );
        await tester.enterText(find.byType(SearchBar), 'Chadia');
        await tester.pumpAndSettle();
        expect(searched, 'Chadia');
        final strings = AppLocalizations.of(tester.element(filter))!;
        await tester.tap(find.byTooltip(strings.clearSearch));
        await tester.pumpAndSettle();
        expect(searched, '');
        await tester.ensureVisible(find.text('Chadia'));
        await tester.tap(find.text('Chadia'));
        await tester.pumpAndSettle();
        expect(opens, 1);
        final send = find.byKey(const ValueKey('dm-send'));
        await tester.ensureVisible(send);
        await tester.pumpAndSettle();
        expect(tester.getSize(send).shortestSide, greaterThanOrEqualTo(48));
        await tester.tap(send);
        expect(sends, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'native Expressive idle to send uses one slot and preserves draft',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final draft = TextEditingController();
      addTearDown(draft.dispose);
      var sent = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: MessageComposer(
                draft: draft,
                replying: null,
                onCancelReply: () {},
                onSend: () => sent++,
              ),
            ),
          ),
        ),
      );
      final slot = find.byKey(const ValueKey('dm-send'));
      final control = find.descendant(
        of: slot,
        matching: find.byType(IconButton),
      );
      expect(
        tester.widget<IconButton>(control).style!.shapeVariant,
        ButtonShapeVariant.square,
      );
      final openingRect = tester.getRect(slot);
      await tester.enterText(
        find.byKey(const ValueKey('dm-composer')),
        'Bonjour',
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<IconButton>(control).style!.shapeVariant,
        ButtonShapeVariant.round,
      );
      expect(tester.getRect(slot), openingRect);
      expect(draft.text, 'Bonjour');
      expect(sent, 0);
      await tester.tap(slot);
      expect(sent, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'iOS preview chat uses Cupertino composer control and content sheet',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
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
      await tester.tap(find.byKey(const ValueKey('sada-nav-destination-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chadia'));
      await tester.pumpAndSettle();
      final action = find.byKey(const ValueKey('dm-send'));
      expect(
        find.descendant(of: action, matching: find.byType(CupertinoButton)),
        findsOneWidget,
      );
      final tools = find.descendant(
        of: find.byType(ChatComposerInput),
        matching: find.byIcon(Icons.add),
      );
      await tester.tap(tools);
      await tester.pumpAndSettle();
      final close = find.text('Close');
      expect(close, findsOneWidget);
      expect(ModalRoute.of(tester.element(close)), isA<CupertinoSheetRoute>());
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('preview uses shared composer and voice review is not a send', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final draft = TextEditingController();
    addTearDown(draft.dispose);
    var sends = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MessageComposer(
              draft: draft,
              replying: null,
              onCancelReply: () {},
              onSend: () => sends++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatComposerInput), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dm-send')));
    await tester.pump(const Duration(seconds: 2));
    final stop = find.byTooltip('Stop recording');
    expect(stop, findsOneWidget);
    await tester.tap(stop);
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(sends, 0);
    await tester.tap(find.byKey(const ValueKey('dm-send')));
    await tester.pumpAndSettle();
    expect(sends, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('preview message tools use a scrollable native sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chadia'));
    await tester.pumpAndSettle();
    final tools = find.descendant(
      of: find.byType(ChatComposerInput),
      matching: find.byIcon(Icons.add),
    );
    expect(tools, findsOneWidget);
    await tester.tap(tools);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.byType(ListTile)),
      findsWidgets,
    );
    expect(
      find.descendant(of: sheet, matching: find.byType(SingleChildScrollView)),
      findsWidgets,
    );
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
