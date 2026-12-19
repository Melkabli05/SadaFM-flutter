import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_message_bubble.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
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
