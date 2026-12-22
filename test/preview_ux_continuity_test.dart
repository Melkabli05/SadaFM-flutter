import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/conversation_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/message_bubble.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/message_composer.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/preview_discovery_language.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/rooms_screen.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  Future<ProviderContainer> render(WidgetTester tester, Widget child) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('preview creation inherits the discovery language', (
    tester,
  ) async {
    final container = await render(
      tester,
      Consumer(
        builder: (context, ref, _) => Scaffold(
          body: TextButton(
            onPressed: () => createDemoRoom(context, ref),
            child: const Text('Create'),
          ),
        ),
      ),
    );
    container.read(previewDiscoveryLanguageProvider.notifier).select('fr');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CreateRoomSheet>(find.byType(CreateRoomSheet))
          .initialLanguage,
      'fr',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'cancel or send a correction or edit restores ordinary composer',
    (tester) async {
      final container = await render(
        tester,
        const ConversationScreen(id: 'chadia'),
      );
      MessageComposer composer() =>
          tester.widget<MessageComposer>(find.byType(MessageComposer));
      MessageBubble bubble(String id) => tester
          .widgetList<MessageBubble>(find.byType(MessageBubble))
          .firstWhere((bubble) => bubble.m.id == id);
      bubble('c5').onReply!();
      await tester.pump();
      composer().draft.text = 'An unfinished reply';
      await tester.pump();
      bubble('c5').onCorrect!();
      await tester.pump();
      composer().draft.text = 'Temporary correction';
      composer().onCancelMode!();
      await tester.pump();
      expect(composer().draft.text, 'An unfinished reply');
      expect(composer().replying?.id, 'c5');

      bubble('c5').onCorrect!();
      await tester.pump();
      composer().draft.text = 'Salut ! On pratique ensemble demain ?';
      composer().onSend();
      await tester.pumpAndSettle();
      expect(composer().draft.text, 'An unfinished reply');
      expect(composer().replying?.id, 'c5');
      expect(
        container.read(chatDraftProvider)['chadia']?.text,
        'An unfinished reply',
      );

      // Seed a recent own message to exercise the edit path without scrolling.
      expect(
        container
            .read(chatProvider.notifier)
            .send('chadia', 'A previous message'),
        isTrue,
      );
      await tester.pumpAndSettle();
      final id = container.read(chatProvider).messages['chadia']!.last.id!;
      bubble(id).onEdit!();
      await tester.pump();
      composer().draft.text = 'A corrected previous message';
      composer().onSend();
      await tester.pumpAndSettle();
      expect(composer().draft.text, 'An unfinished reply');
      expect(composer().replying?.id, 'c5');
      composer().onCancelReply();
      await tester.pump();
      expect(composer().draft.text, 'An unfinished reply');
      expect(composer().replying, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'clear chat requires confirmation and preserves the unsent text',
    (tester) async {
      final container = await render(
        tester,
        const ConversationScreen(id: 'chadia'),
      );
      final previous = container.read(chatProvider).messages['chadia']!.length;
      final initial = tester
          .widgetList<MessageBubble>(find.byType(MessageBubble))
          .firstWhere((bubble) => bubble.m.id == 'c5');
      initial.onReply!();
      await tester.pump();
      MessageComposer composer() =>
          tester.widget<MessageComposer>(find.byType(MessageComposer));
      composer().draft.text = 'Keep this draft';
      await tester.pump();
      Future<void> openClear() async {
        await tester.tap(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byTooltip('More actions'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(MenuItemButton, 'Clear chat history'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Clear this chat history?'), findsOneWidget);
      }

      await openClear();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(container.read(chatProvider).messages['chadia']!.length, previous);
      await openClear();
      await tester.tap(find.widgetWithText(FilledButton, 'Clear chat history'));
      await tester.pumpAndSettle();
      expect(container.read(chatProvider).messages['chadia'], isEmpty);
      expect(composer().draft.text, 'Keep this draft');
      expect(composer().replying, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
