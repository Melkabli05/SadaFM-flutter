import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  test('room session owns the reply target and its draft', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(roomSessionProvider.notifier);
    controller.join(demoRooms.singleWhere((room) => room.id == 'host-topic'));
    controller.selectReply('round');
    controller.saveDraft('My answer');
    expect(container.read(roomSessionProvider).replyToId, 'round');
    expect(controller.comment('My answer'), isTrue);
    final sent = container.read(roomSessionProvider);
    expect(sent.comments.single.replyTo, 'round');
    expect(sent.replyToId, isNull);
    expect(sent.draft, isEmpty);

    controller.selectReply('round');
    controller.saveDraft('Keep this');
    controller.deleteComment('round');
    expect(container.read(roomSessionProvider).replyToId, isNull);
    expect(container.read(roomSessionProvider).draft, 'Keep this');
    controller.selectReply('round');
    expect(container.read(roomSessionProvider).replyToId, isNull);
  });

  testWidgets('minimizing and returning retains the reply context', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'english');
    final controller = container.read(roomSessionProvider.notifier);
    controller.selectReply('icebreaker');
    final field = find.byKey(const ValueKey('preview-room-comment-english'));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'My icebreaker');
    final router = container.read(routerProvider);
    router.go('/rooms');
    await tester.pumpAndSettle();
    router.go('/room/english');
    await tester.pumpAndSettle();
    expect(find.byType(RoomCommentReplyBanner), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, 'My icebreaker');
    expect(container.read(roomSessionProvider).replyToId, 'icebreaker');
    expect(tester.takeException(), isNull);
  });

  testWidgets('minimized host room is unique and provides join stage', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'host-listening');
    container.read(routerProvider).go('/rooms');
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('preview-room-return-bar'));
    final join = find.descendant(
      of: bar,
      matching: find.byTooltip('Join the stage'),
    );
    expect(join, findsOneWidget);
    expect(
      find.descendant(of: bar, matching: find.byTooltip('Raise hand')),
      findsNothing,
    );
    expect(
      find.text('Evening conversation'),
      findsNWidgets(2),
    ); // Card and return bar.
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(container.read(roomSessionProvider).onStage, isTrue);
    expect(container.read(roomSessionProvider).muted, isTrue);
  });

  testWidgets(
    'host can start an activity without losing a compact keyboard draft',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(320, 568),
      );
      final field = find.byKey(
        const ValueKey('preview-room-comment-host-topic'),
      );
      await tester.enterText(field, 'My unsent comment');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      final start = find.text('Start an activity');
      expect(start, findsOneWidget);
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Start an activity'),
        ),
        findsOneWidget,
      );
      expect(container.read(roomSessionProvider).draft, 'My unsent comment');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'roster observes the Micro-Mic turn and dismisses when released',
    (tester) async {
      final container = await openPreviewRoom(tester, 'micro-mic');
      final controller = container.read(roomSessionProvider.notifier);
      controller.respondToPreviewMicroMic(true);
      await tester.pumpAndSettle();
      // Open the same roster presenter used by the stage or More menu.
      final stage = find.byType(ParticipantStage).first;
      final context = tester.element(stage);
      final roomId = container.read(roomSessionProvider).room!.id;
      final closed = showPreviewRoomRoster(context, roomId, stage: true);
      await tester.pumpAndSettle();
      final roster = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byWidgetPredicate(
          (w) => w is ParticipantStage && w.allSpeakers,
        ),
      );
      final badge = find.descendant(
        of: roster,
        matching: find.byType(RoomShortTurnBadge),
      );
      expect(badge, findsOneWidget);
      final remaining = tester.widget<RoomShortTurnBadge>(badge).seconds;
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widget<RoomShortTurnBadge>(badge).seconds,
        lessThan(remaining),
      );
      controller.leave();
      await tester.pumpAndSettle();
      await closed;
      expect(roster, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
