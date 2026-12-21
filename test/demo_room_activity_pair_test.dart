import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  testWidgets('a crowded preview room can switch between poll and quiz', (
    tester,
  ) async {
    final container = await openPreviewRoom(
      tester,
      'full-stage',
      size: const Size(320, 568),
    );
    final open = find.byKey(const ValueKey('demo-room-activity-peek'));
    final switcher = find.byKey(const ValueKey('demo-room-switch-activity'));
    final vote = find.byKey(const ValueKey('demo-poll-option-0'));
    final quizChoice = find.byKey(const ValueKey('activity-answer-1'));

    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Quick quiz'), findsOneWidget);
    expect(quizChoice, findsNothing);
    await tester.tap(vote);
    await tester.pumpAndSettle();

    await tester.tap(switcher);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Poll'), findsOneWidget);
    expect(vote, findsNothing);
    expect(quizChoice, findsOneWidget);
    await tester.tap(quizChoice);
    await tester.pumpAndSettle();

    await tester.tap(switcher);
    await tester.pumpAndSettle();
    expect(find.descendant(of: vote, matching: find.text('7')), findsOneWidget);
    final session = container.read(roomSessionProvider);
    expect(session.responseFor(DemoActivity.poll).choice, 0);
    expect(session.responseFor(DemoActivity.quiz).choice, 1);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(open);
    await tester.pumpAndSettle();
    await tester.tap(switcher);
    await tester.pumpAndSettle();
    expect(find.text('Hit the road'), findsOneWidget);
    expect(quizChoice, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching a host game preserves its draft and the poll vote', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'host-topic');
    final controller = container.read(roomSessionProvider.notifier);
    controller.preview(DemoActivity.poll);
    controller.chooseActivityAnswer(DemoActivity.poll, 1);
    controller.preview(DemoActivity.wordClue);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('demo-room-activity-peek')));
    await tester.pumpAndSettle();

    final field = find.byKey(const ValueKey('demo-activity-draft-wordClue'));
    final switcher = find.byKey(const ValueKey('demo-room-switch-activity'));
    await tester.enterText(field, 'banana');
    await tester.tap(switcher);
    await tester.pumpAndSettle();
    final selectedVote = find.byKey(const ValueKey('demo-poll-option-1'));
    expect(
      find.descendant(of: selectedVote, matching: find.text('5')),
      findsOneWidget,
    );
    await tester.tap(switcher);
    await tester.pumpAndSettle();
    expect(find.text('banana'), findsOneWidget);
    await tester.tap(find.text('End preview'));
    await tester.pumpAndSettle();

    final session = container.read(roomSessionProvider);
    expect(session.activities, [DemoActivity.poll]);
    expect(session.activityChoice, 1);
    expect(session.activityResponses.containsKey(DemoActivity.wordClue), false);
    expect(tester.takeException(), isNull);
  });
}
