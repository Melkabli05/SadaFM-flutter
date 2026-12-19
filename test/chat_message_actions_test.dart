import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_message_bubble.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('swipe to reply mirrors in ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final actions = <DmMessageAction>[];
      final message = DmMessage.fromJson({
        'id': 'swipe',
        'conversationId': 'thread',
        'senderId': 'peer',
        'clientMsgId': 'client',
        'kind': 'TEXT',
        'body': 'Swipe this message to reply',
        'deleted': false,
        'createdAt': '2026-12-19T00:00:00Z',
        'reactions': [],
      });
      Future<void> show(bool active) => tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: SadaTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(36),
              child: DmMessageBubble(
                message: message,
                own: false,
                active: active,
                onAction: actions.add,
              ),
            ),
          ),
        ),
      );
      await show(true);
      await tester.pumpAndSettle();
      final bubble = find.text('Swipe this message to reply');
      final sign = locale.languageCode == 'ar' ? -1.0 : 1.0;
      await tester.drag(bubble, Offset(sign * -100, 0));
      await tester.pumpAndSettle();
      await tester.drag(bubble, Offset(sign * 28, 0));
      await tester.pumpAndSettle();
      await tester.drag(bubble, const Offset(0, 80));
      await tester.pumpAndSettle();
      expect(actions, isEmpty);

      final gesture = await tester.startGesture(tester.getCenter(bubble));
      await gesture.moveBy(Offset(sign * 88, 0));
      await tester.pump();
      expect(find.byIcon(Icons.reply), findsOneWidget);
      await gesture.moveBy(Offset(sign * -44, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(actions, isEmpty);
      expect(find.byIcon(Icons.reply), findsNothing);

      await tester.drag(bubble, Offset(sign * 115, 0));
      await tester.pumpAndSettle();
      expect(actions, [DmMessageAction.reply]);
      expect(find.byIcon(Icons.reply), findsNothing);

      await show(false);
      await tester.pumpAndSettle();
      await tester.drag(bubble, Offset(sign * 115, 0));
      await tester.pumpAndSettle();
      expect(actions, [DmMessageAction.reply]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('one narrow RTL panel supports long press and reactions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final picked = <String>[];
    final actions = <DmMessageAction>[];
    final message = DmMessage.fromJson({
      'id': 'one',
      'conversationId': 'thread',
      'senderId': 'peer',
      'clientMsgId': 'client',
      'kind': 'TEXT',
      'body': 'Hello',
      'deleted': false,
      'createdAt': '2026-12-19T00:00:00Z',
      'reactions': [],
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: SadaTheme.light,
        home: Scaffold(
          body: Center(
            child: DmMessageBubble(
              message: message,
              own: false,
              active: true,
              selectedReaction: '👍',
              onReaction: picked.add,
              onAction: actions.add,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final more = find.byKey(const ValueKey('dm-actions-one'));
    await tester.longPress(find.text('Hello'));
    await tester.pumpAndSettle();
    final thumb = find.byKey(const ValueKey('dm-reaction-👍'));
    final heart = find.byKey(const ValueKey('dm-reaction-❤️'));
    expect(thumb.hitTestable(), findsOneWidget);
    expect(heart.hitTestable(), findsOneWidget);
    expect(find.byType(MenuItemButton), findsWidgets);
    expect(tester.getRect(thumb).size.shortestSide, greaterThanOrEqualTo(48));

    await tester.tap(heart);
    await tester.pumpAndSettle();
    expect(picked, ['❤️']);
    expect(thumb, findsNothing);
    expect(actions, isEmpty);

    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(thumb, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
