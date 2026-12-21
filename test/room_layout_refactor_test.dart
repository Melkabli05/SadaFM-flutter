import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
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

  testWidgets(
    '320dp keyboard keeps the crowded stage cue and draft; resize keeps the feed and composer',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'full-stage',
        size: const Size(320, 568),
      );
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
}
