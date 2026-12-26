import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_adaptive_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_scaffold.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  test('activity shortcut leaves room for voice and text at all widths', () {
    bool fits(
      double width, {
      bool keyboard = false,
      bool large = false,
      bool returnAction = false,
    }) => roomActivityFitsDock(
      width: width,
      keyboardOpen: keyboard,
      largeText: large,
      hasReturnAction: returnAction,
    );
    expect(fits(304), isFalse);
    expect(fits(358), isTrue);
    expect(fits(358, returnAction: true), isFalse);
    expect(fits(358, large: true), isFalse);
    expect(fits(600, large: true, returnAction: true), isTrue);
    expect(fits(840, keyboard: true), isFalse);
  });

  test('activity reserves readable conversation without crowding the game', () {
    expect(roomActivityCommentsReserve(180, 14), 0);
    expect(roomActivityCommentsReserve(200, 14), 72);
    expect(roomActivityCommentsReserve(210, 28), 0);
    expect(roomActivityCommentsReserve(250, 28), greaterThanOrEqualTo(80));
    expect(roomActivityCommentsReserve(800, 14), 135);
  });

  test('activity stage reserves a real slot for extra speakers', () {
    for (final count in [1, 2, 4, 8, 10, 12]) {
      for (final width in [96.0, 196.0, 244.0, 304.0, 358.0, 560.0]) {
        final visible = gameStagePreviewCount(width, count);
        final slots = visible + (visible < count ? 1 : 0);
        expect(visible, greaterThan(0));
        expect(visible, lessThanOrEqualTo(count));
        expect(
          slots,
          lessThanOrEqualTo(
            width >= 560 ? 12 : (width / 28).floor().clamp(2, 9),
          ),
        );
      }
    }
    expect(gameStagePreviewCount(196, 8), 6);
    expect(gameStagePreviewCount(304, 12), 8);
    expect(gameStagePreviewCount(560, 12), 12);
  });

  test('room panes use local width, preserve a readable gutter, and cap wide content', () {
    RoomLayoutMetrics layout(
      double width, {
      double height = 800,
      bool largeText = false,
    }) => roomLayoutMetrics(
      width: width,
      windowHeight: height,
      largeText: largeText,
    );

    expect(layout(320), (split: false, inset: 8.0, paneWidth: 304.0));
    expect(layout(390), (split: false, inset: 16.0, paneWidth: 358.0));
    expect(layout(600).split, isFalse);
    expect(layout(600, height: 480).split, isTrue);
    expect(layout(600, height: 480, largeText: true).split, isFalse);
    expect(layout(839).split, isFalse);
    expect(layout(840), (split: true, inset: 24.0, paneWidth: 384.0));
    expect(layout(840, largeText: true).split, isFalse);
    expect(layout(1024, largeText: true).split, isFalse);
    expect(layout(1200, largeText: true).split, isTrue);
    expect(layout(1600), (split: true, inset: 160.0, paneWidth: 628.0));
  });

  testWidgets(
    'room margins align the dock and reflow expanded text without losing a draft',
    (tester) async {
      final container = await openPreviewRoom(tester, 'full-stage');
      final dock = find.byKey(const ValueKey('live-room-dock'));
      final frame = find.byType(RoomAdaptiveLayout);
      final field = find.byKey(
        const ValueKey('preview-room-comment-full-stage'),
      );
      final editor = tester.widget<TextField>(field).controller!;
      await tester.enterText(field, 'My travel question');
      await tester.pumpAndSettle();
      for (final (width, inset) in [(320.0, 8.0), (390.0, 16.0)]) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pumpAndSettle();
        expect(tester.getRect(frame).left, closeTo(inset, .01));
        expect(tester.getRect(dock).left, closeTo(inset, .01));
        expect(tester.getRect(dock).right, closeTo(width - inset, .01));
        expect(tester.widget<TextField>(field).controller, same(editor));
        expect(tester.takeException(), isNull);
      }

      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpAndSettle();
      expect(tester.widget<RoomAdaptiveLayout>(frame).split, isTrue);
      expect(tester.getRect(frame).left, 24);
      expect(tester.getSize(dock).width, lessThanOrEqualTo(840));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.widget<RoomAdaptiveLayout>(frame).split, isFalse);
      expect(tester.getRect(frame).width, lessThanOrEqualTo(840));
      expect(tester.widget<TextField>(field).controller, same(editor));
      expect(editor.text, 'My travel question');
      expect(container.read(roomSessionProvider).draft, editor.text);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'stage geometry fits crowded rooms at narrow and regular phone widths',
    () {
      for (final speakers in [8, 10, 12]) {
        expect(stageColumnCount(304, speakers, false), 3);
        expect(stageColumnCount(366, speakers, false), 4);
        expect(stageColumnCount(304, speakers, true), 2);
      }
    },
  );

  test('shared stage metrics keep one to twelve seats within a local pane', () {
    for (final width in [96.0, 244.0, 304.0, 366.0, 632.0]) {
      for (final count in [1, 2, 3, 4, 5, 6, 8, 10, 12]) {
        for (final largeText in [false, true]) {
          final grid = stageTileMetrics(width, count, largeText);
          final compact = stageTileMetrics(
            width,
            count,
            largeText,
            compact: true,
          );
          expect(grid.width, lessThanOrEqualTo(width));
          expect(grid.radius * 2, lessThanOrEqualTo(grid.width));
          expect(grid.previewLimit, compact.previewLimit * 2);
          expect(grid.width, compact.width);
          expect(grid.radius, compact.radius);
        }
      }
    }
  });

  test(
    'prioritizes both readable comments and a speaker over an activity peek',
    () {
      RoomStageFit fit(double height, {bool keyboard = false}) => fitRoomStage(
        paneWidth: 296,
        paneHeight: height,
        speakers: 12,
        textSize: 16,
        largeText: false,
        keyboardOpen: keyboard,
        split: false,
        hasActivityPeek: true,
      );
      expect(fit(190).summary, isTrue);
      expect(fit(190).activityPeek, isFalse);
      expect(fit(580).grid, isTrue);
      expect(fit(580).activityPeek, isTrue);
      final keyboard = fit(142, keyboard: true);
      expect(keyboard.summary, isTrue);
      expect(keyboard.activityPeek, isFalse);
      expect(keyboard.grid, isFalse);
      expect(keyboard.summaryWithAudience, isFalse);
      expect(fit(90, keyboard: true).summary, isFalse);
    },
  );

  test('inline activity spends only surplus room space', () {
    RoomStageFit fit(double height, {bool keyboard = false}) => fitRoomStage(
      paneWidth: 400,
      paneHeight: height,
      speakers: 4,
      textSize: 16,
      largeText: false,
      keyboardOpen: keyboard,
      split: false,
      hasActivityPeek: true,
      inlineActivityHeight: 144,
    );
    expect(fit(620).activityInline, isTrue);
    expect(fit(620).grid, isTrue);
    expect(fit(320).activityInline, isFalse);
    expect(fit(620, keyboard: true).activityInline, isFalse);
  });

  testWidgets(
    'preview keeps compact stage labels and readable input and activity text',
    (tester) async {
      final container = await openPreviewRoom(tester, 'full-stage');
      final room = container.read(roomSessionProvider).room!;
      final host = find.descendant(
        of: find.byKey(ValueKey('room-game-speaker-${room.host}')),
        matching: find.text(room.host),
      );
      // The compact game rail uses one 48dp roster target; labels only
      // appear if all visible slots have enough width.
      if (host.evaluate().isNotEmpty) {
        expect(
          tester.widget<Text>(host).style?.fontSize,
          lessThanOrEqualTo(12),
        );
      }
      expect(
        find.byKey(const ValueKey('room-game-stage-rail')),
        findsOneWidget,
      );
      final composer = find.byKey(
        const ValueKey('preview-room-comment-full-stage'),
      );
      expect(tester.widget<TextField>(composer).style?.fontSize, 14);
      final activity = find.byKey(const ValueKey('demo-room-activity-peek'));
      final tile = tester.widget<ListTile>(
        find.descendant(of: activity, matching: find.byType(ListTile)),
      );
      expect(tile.titleTextStyle?.fontSize, 14);
      // The prompt is content, not metadata. Use the existing compact,
      // readable activity body role while leaving stage names and chrome smaller.
      expect(tile.subtitleTextStyle?.fontSize, 14);
      expect(tester.getSize(activity).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '320dp keyboard keeps the crowded stage cue and draft; resize keeps the feed and composer',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'full-stage',
        size: const Size(320, 568),
      );
      expect(find.byType(RoomScaffold), findsOneWidget);
      expect(find.byType(RoomDockSurface), findsOneWidget);
      final session = container.read(roomSessionProvider.notifier);
      for (var index = 0; index < 15; index++) {
        session.comment('Comment $index in this crowded room.');
      }
      await tester.pumpAndSettle();

      final feed = find.byKey(const ValueKey('preview-room-comments-scroll'));
      final field = find.byKey(
        const ValueKey('preview-room-comment-full-stage'),
      );
      final scroll = tester.widget<ListView>(feed).controller!;
      final input = tester.widget<TextField>(field);
      await tester.drag(feed, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(0));
      await tester.enterText(field, 'My unsent travel reply');

      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      final stage = find.byKey(const ValueKey('preview-room-stage-summary'));
      expect(stage.hitTestable(), findsOneWidget);
      expect(find.text('Karim · Speaking'), findsOneWidget);
      expect(tester.getRect(field).bottom, lessThanOrEqualTo(308));
      expect(
        find.byKey(const ValueKey('preview-toggle-speakers')),
        findsNothing,
      );
      expect(tester.getRect(feed).height, greaterThanOrEqualTo(48));

      final position = scroll.position;
      final pixels = position.pixels;
      tester.view.physicalSize = const Size(920, 820);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field).controller,
        same(input.controller),
      );
      expect(tester.widget<TextField>(field).focusNode, same(input.focusNode));
      expect(input.focusNode!.hasFocus, isTrue);
      expect(scroll.position, same(position));
      expect(scroll.offset, closeTo(pixels, 1));
      expect(
        container.read(roomSessionProvider).draft,
        'My unsent travel reply',
      );
      expect(container.read(roomSessionProvider).room?.id, 'full-stage');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '320dp speaking moderator keeps mic and draft when return moves into tools',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final container = await openPreviewRoom(
          tester,
          'arabic-topic',
          size: const Size(320, 568),
        );
        await tester.tap(find.byTooltip('Join the stage'));
        await tester.pumpAndSettle();
        expect(container.read(roomSessionProvider).onStage, isTrue);
        final field = find.byKey(
          const ValueKey('preview-room-comment-arabic-topic'),
        );
        final editor = tester.widget<TextField>(field).controller;
        await tester.enterText(field, 'My unsent book recommendation');
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();

        expect(find.byTooltip('Unmute').hitTestable(), findsOneWidget);
        expect(
          find.byKey(const ValueKey('room-send-comment')).hitTestable(),
          findsOneWidget,
        );
        expect(find.byTooltip('Back to audience'), findsNothing);
        await tester.tap(find.byTooltip('More actions'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('See all speakers'));
        await tester.tap(find.text('See all speakers'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('preview-stage-speaker-Adam')),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(RegExp(r'Adam, Host')), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const ValueKey('preview-stage-speaker-Jilali')),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(RegExp(r'Jilali, Moderator')),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('More actions'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Back to audience'));
        await tester.tap(find.text('Back to audience'));
        await tester.pumpAndSettle();
        expect(container.read(roomSessionProvider).onStage, isFalse);
        expect(
          container.read(roomSessionProvider).draft,
          'My unsent book recommendation',
        );
        expect(tester.widget<TextField>(field).controller, same(editor));
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
}
