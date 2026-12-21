import 'package:flutter/services.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_gesture.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';

Future<ProviderContainer> _showRoom(
  WidgetTester tester, {
  bool host = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SadaApp.preview(),
    ),
  );
  container
      .read(roomSessionProvider.notifier)
      .join(
        DemoRoom(
          'comment-test',
          'Conversation practice',
          'en',
          host ? 'Jilali' : 'Chadia',
          18,
          owned: host,
          entry: host ? DemoRoomEntry.speaker : DemoRoomEntry.moderator,
          seedComments: [
            const DemoRoomComment('Nora', 'I go yesterday.', id: 'target'),
            if (!host)
              for (var index = 0; index < 18; index++)
                DemoRoomComment(
                  'Adam',
                  'Comment number $index',
                  id: 'comment-$index',
                ),
          ],
        ),
      );
  container.read(routerProvider).go('/room/comment-test');
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('comments have no dots and can open actions from the keyboard', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RoomCommentGesture(
            label: 'Nora. Hello there.',
            onOpenActions: () => opened++,
            onReplySelected: null,
            child: const Text('Hello there.'),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.more_horiz), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(opened, 1);
    await tester.longPress(find.text('Hello there.'));
    expect(opened, 2);
  });

  testWidgets(
    'demo mentions use room participants and stay attached after send',
    (tester) async {
      final container = await _showRoom(tester, host: true);
      final field = find.byKey(
        const ValueKey('preview-room-comment-comment-test'),
      );
      expect(find.byTooltip('Choose a GIF').hitTestable(), findsOneWidget);
      expect(find.byTooltip('React to the room').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Mention a participant'), findsNothing);
      await tester.enterText(field, '@No');
      await tester.pumpAndSettle();
      final nora = find.byKey(const ValueKey('room-mention-choice-Nora'));
      await tester.tap(nora);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, '@Nora ');
      await tester.enterText(field, '@Nora nice one!');
      await tester.tap(find.byKey(const ValueKey('room-send-comment')));
      await tester.pumpAndSettle();
      final comment = container.read(roomSessionProvider).comments.single;
      expect(comment.text, '@Nora nice one!');
      expect(comment.mentions.single.userId, 'Nora');
      expect(comment.mentions.single.length, 5);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('direct room reactions do not replace a draft', (tester) async {
    final container = await _showRoom(tester, host: true);
    final field = find.byKey(
      const ValueKey('preview-room-comment-comment-test'),
    );
    await tester.enterText(field, 'Keep this draft');
    await tester.tap(find.byTooltip('React to the room'));
    await tester.pumpAndSettle();
    final strip = find.byKey(const ValueKey('room-reaction-strip'));
    expect(strip, findsOneWidget);
    final fire = find.byKey(const ValueKey('room-reaction-FIRE'));
    await tester.ensureVisible(fire);
    await tester.tap(fire);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    expect(strip, findsNothing);
    expect(container.read(roomSessionProvider).draft, 'Keep this draft');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'typing keeps the stage and either keyboard dismissal preserves the draft',
    (tester) async {
      final container = await _showRoom(tester, host: true);
      addTearDown(tester.view.resetViewInsets);
      final field = find.byKey(
        const ValueKey('preview-room-comment-comment-test'),
      );
      final hide = find.byTooltip('Hide keyboard');
      await tester.enterText(field, 'Keep this draft');
      tester.view.viewInsets = const FakeViewPadding(bottom: 330);
      await tester.pumpAndSettle();
      expect(find.byType(ParticipantStage), findsOneWidget);
      expect(hide.hitTestable(), findsOneWidget);
      expect(tester.getSize(hide).shortestSide, greaterThanOrEqualTo(48));
      final focus = tester.widget<TextField>(field).focusNode!;
      expect(focus.hasFocus, isTrue);
      final feed = find.byKey(const ValueKey('preview-room-comments-scroll'));
      final blank = tester.getBottomRight(feed) - const Offset(20, 24);
      await tester.tapAt(blank);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(container.read(roomSessionProvider).draft, 'Keep this draft');

      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      await tester.tap(hide);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(
        tester.testTextInput.log.any((call) => call.method == 'TextInput.hide'),
        isTrue,
      );

      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      final strip = find.byKey(const ValueKey('room-reaction-strip'));
      await tester.tap(find.byKey(const ValueKey('room-reaction-shortcut')));
      await tester.pumpAndSettle();
      expect(strip, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(strip, findsOneWidget);
      expect(container.read(roomSessionProvider).room?.id, 'comment-test');
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(strip, findsNothing);
      expect(hide, findsNothing);
      expect(container.read(roomSessionProvider).draft, 'Keep this draft');
      expect(find.text('Conversation practice'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'only the comments list scrolls; swipe replies and long press reacts',
    (tester) async {
      final container = await _showRoom(tester);
      final stage = find.byType(ParticipantStage);
      final feed = find.byKey(const ValueKey('preview-room-comments-scroll'));
      final target = find.textContaining('I go yesterday.', findRichText: true);
      final stagePosition = tester.getTopLeft(stage);
      await tester.drag(feed, const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(stage), stagePosition);
      expect(target.hitTestable(), findsNothing);
      await tester.drag(feed, const Offset(0, 550));
      await tester.pumpAndSettle();

      await tester.drag(target, const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('Replying to'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );
      await tester.tap(find.byTooltip('Clear reply'));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      await tester.longPress(target);
      await tester.pumpAndSettle();
      final palette = find.byKey(const ValueKey('message-reaction-palette'));
      final menu = find.byKey(const ValueKey('message-actions-menu'));
      expect(palette, findsOneWidget);
      expect(menu, findsOneWidget);
      expect(
        tester.getRect(palette).bottom,
        lessThan(tester.getRect(menu).top),
      );
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Suggest a correction'), findsOneWidget);
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('Delete comment'), findsNothing);
      await tester.tap(find.byTooltip('Applause'));
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).myReactions, {
        'target': 'CLAP',
      });
      await tester.longPress(target);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No report was sent'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Close'));
      await tester.pumpAndSettle();

      await tester.longPress(target);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Suggest a correction'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('room-correction-text')),
        'I went yesterday.',
      );
      await tester.pumpAndSettle();
      final send = find.text('Send correction');
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      final correction = container.read(roomSessionProvider).comments.single;
      expect(correction.replyTo, 'target');
      expect(correction.corrected, 'I went yesterday.');

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('only the demo host can confirm deletion', (tester) async {
    final container = await _showRoom(tester, host: true);
    expect(
      container.read(roomSessionProvider).visibleComments.single.id,
      'target',
    );
    await tester.longPress(
      find.textContaining('I go yesterday.', findRichText: true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete comment'));
    await tester.pumpAndSettle();
    expect(container.read(roomSessionProvider).visibleComments, hasLength(1));
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(container.read(roomSessionProvider).visibleComments, isEmpty);
  });
}
