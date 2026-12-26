import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSheetRoute;
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_launcher.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/demo_activity_workspace.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  testWidgets('ending the last preview activity does not expand the next one', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'host-topic');
    final controller = container.read(roomSessionProvider.notifier);
    final composer = find.byKey(
      const ValueKey('preview-room-comment-host-topic'),
    );
    await tester.enterText(composer, 'Keep my comments');
    controller.preview(DemoActivity.quiz);
    await tester.pumpAndSettle();
    final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
    await tester.tap(peek);
    await tester.pumpAndSettle();
    final expanded = find.byType(DemoActivityWorkspace);
    expect(expanded, findsOneWidget);
    controller.endPreview(DemoActivity.quiz);
    await tester.pumpAndSettle();
    expect(expanded, findsNothing);
    controller.preview(DemoActivity.wordClue);
    await tester.pumpAndSettle();
    expect(expanded, findsNothing);
    expect(peek, findsOneWidget);
    expect(container.read(roomSessionProvider).draft, 'Keep my comments');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'preview story completes locally, retains consent and resets on next game',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(390, 844),
      );
      final controller = container.read(roomSessionProvider.notifier);
      controller.preview(DemoActivity.storyChain);
      controller.saveActivityDraft(DemoActivity.storyChain, 'A bird landed.');
      controller.submitActivityAnswer(DemoActivity.storyChain);
      await tester.pumpAndSettle();
      final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
      await tester.tap(peek);
      await tester.pumpAndSettle();
      final finish = find.text('Finish story');
      await tester.ensureVisible(finish);
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).previewStoryCompleted, isTrue);
      final anonymous = find.byKey(const ValueKey('story-consent-anonymous'));
      await tester.ensureVisible(anonymous);
      await tester.tap(anonymous);
      await tester.pumpAndSettle();
      expect(
        container.read(roomSessionProvider).previewStoryConsent,
        StoryConsent.anonymous,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(peek);
      await tester.pumpAndSettle();
      expect(
        tester.widget<RadioListTile<StoryConsent>>(anonymous).selected,
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      controller.endPreview(DemoActivity.storyChain);
      controller.preview(DemoActivity.storyChain);
      await tester.pumpAndSettle();
      expect(
        container.read(roomSessionProvider).previewStoryCompleted,
        isFalse,
      );
      expect(container.read(roomSessionProvider).previewStoryConsent, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  test('starting an occupied game or poll never resets its response', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(roomSessionProvider.notifier);
    controller.join(demoRooms.singleWhere((room) => room.id == 'host-topic'));
    controller.preview(DemoActivity.wordClue);
    controller.saveActivityDraft(DemoActivity.wordClue, 'banana');
    expect(container.read(roomSessionProvider).startableActivities, [
      DemoActivity.poll,
    ]);
    controller.preview(DemoActivity.quiz);
    controller.preview(DemoActivity.wordClue);
    controller.preview(DemoActivity.poll);
    controller.chooseActivityAnswer(DemoActivity.poll, 1);
    controller.preview(DemoActivity.poll);
    final session = container.read(roomSessionProvider);
    expect(session.activities, [DemoActivity.poll, DemoActivity.wordClue]);
    expect(session.responseFor(DemoActivity.wordClue).draft, 'banana');
    expect(session.responseFor(DemoActivity.poll).choice, 1);
    expect(session.startableActivities, isEmpty);
    controller.endPreview(DemoActivity.wordClue);
    expect(
      container.read(roomSessionProvider).startableActivities,
      contains(DemoActivity.quiz),
    );
  });

  for (final size in [const Size(320, 568), const Size(840, 800)]) {
    testWidgets('preview activity closes with its room at ${size.width}dp', (
      tester,
    ) async {
      final container = await openPreviewRoom(tester, 'host-topic', size: size);
      final controller = container.read(roomSessionProvider.notifier);
      controller.preview(DemoActivity.wordClue);
      await tester.pumpAndSettle();
      final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
      final context = tester.element(peek);
      final launcher = showActivityLauncher(context, roomId: 'host-topic');
      await tester.pumpAndSettle();
      final poll = find.text(DemoActivity.poll.label(context));
      expect(poll, findsOneWidget);
      expect(find.text(DemoActivity.quiz.label(context)), findsNothing);
      await tester.tap(poll);
      await tester.pumpAndSettle();
      expect(await launcher, DemoActivity.poll);
      expect(
        container.read(roomSessionProvider).activity,
        DemoActivity.wordClue,
      );

      final opened = showDemoActivityWorkspace(
        context,
        'host-topic',
        DemoActivity.wordClue,
      );
      await tester.pumpAndSettle();
      final workspace = find.byType(DemoActivityWorkspace);
      expect(workspace, findsOneWidget);
      final route = ModalRoute.of(tester.element(workspace));
      if (size.width >= 600) {
        expect(route, isA<DialogRoute>());
        expect(tester.getSize(workspace).width, lessThanOrEqualTo(560));
      } else {
        expect(route, isA<CupertinoSheetRoute>());
      }
      controller.leave();
      await tester.pumpAndSettle();
      await opened;
      expect(workspace, findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }

  testWidgets('tall iOS choice-only activity uses a smaller native sheet', (
    tester,
  ) async {
    final container = await openPreviewRoom(
      tester,
      'full-stage',
      size: const Size(390, 844),
    );
    final anchor = tester.element(
      find.byKey(const ValueKey('demo-room-activity-peek')),
    );
    unawaited(
      showDemoActivityWorkspace(anchor, 'full-stage', DemoActivity.poll),
    );
    await tester.pumpAndSettle();
    final workspace = find.byType(DemoActivityWorkspace);
    final route =
        ModalRoute.of(tester.element(workspace)) as CupertinoSheetRoute;
    expect(route.topGap, .35);
    await tester.tap(find.byKey(const ValueKey('demo-poll-option-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('demo-room-switch-activity')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('activity-answer-1')));
    await tester.pumpAndSettle();
    expect(
      container.read(roomSessionProvider).responseFor(DemoActivity.poll).choice,
      0,
    );
    expect(
      container.read(roomSessionProvider).responseFor(DemoActivity.quiz).choice,
      1,
    );
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('tall iOS word input stays in the room above keyboard', (
    tester,
  ) async {
    final container = await openPreviewRoom(
      tester,
      'host-topic',
      size: const Size(390, 844),
    );
    final controller = container.read(roomSessionProvider.notifier);
    controller.preview(DemoActivity.wordClue);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('demo-room-activity-peek')));
    await tester.pumpAndSettle();
    expect(find.byType(DemoActivityWorkspace), findsNothing);
    expect(
      find.byKey(const ValueKey('room-return-to-chat-composer')),
      findsOneWidget,
    );
    final field = find.byKey(const ValueKey('demo-activity-draft-wordClue'));
    await tester.enterText(field, 'banana');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('room-send-comment')).hitTestable(),
      findsOneWidget,
    );
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(
      container
          .read(roomSessionProvider)
          .responseFor(DemoActivity.wordClue)
          .draft,
      'banana',
    );
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
    'preview can vote inline, switch activities and keep the comment draft',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(1024, 900),
      );
      final controller = container.read(roomSessionProvider.notifier);
      controller.preview(DemoActivity.poll);
      await tester.pumpAndSettle();
      final inline = find.byKey(const ValueKey('preview-inline-poll'));
      expect(inline, findsOneWidget);
      final composer = find.byKey(
        const ValueKey('preview-room-comment-host-topic'),
      );
      await tester.enterText(composer, 'My comment draft');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-inline-poll-option-0')));
      await tester.pumpAndSettle();
      expect(
        container
            .read(roomSessionProvider)
            .responseFor(DemoActivity.poll)
            .choice,
        0,
      );
      expect(find.byType(DemoActivityWorkspace), findsNothing);
      expect(find.text('My comment draft'), findsOneWidget);
      controller.preview(DemoActivity.quiz);
      await tester.pumpAndSettle();
      final switcher = find.byKey(
        const ValueKey('preview-room-switch-activity'),
      );
      await tester.tap(switcher);
      await tester.pumpAndSettle();
      expect(inline, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('room-inline-poll-option-1')));
      await tester.pumpAndSettle();
      expect(
        container
            .read(roomSessionProvider)
            .responseFor(DemoActivity.poll)
            .choice,
        1,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(inline, findsNothing);
      expect(find.text('My comment draft'), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(inline, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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
    expect(tester.widget<RoomActivitySwitch>(switcher).label, 'Quick quiz');
    expect(switcher.hitTestable(), findsOneWidget);
    expect(quizChoice, findsNothing);
    await tester.tap(vote);
    await tester.pumpAndSettle();

    await tester.tap(switcher);
    await tester.pumpAndSettle();
    expect(tester.widget<RoomActivitySwitch>(switcher).label, 'Poll');
    expect(switcher.hitTestable(), findsOneWidget);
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

  testWidgets(
    'switching a host game preserves its contextual draft and poll vote',
    (tester) async {
      final container = await openPreviewRoom(tester, 'host-topic');
      final controller = container.read(roomSessionProvider.notifier);
      controller.preview(DemoActivity.poll);
      controller.chooseActivityAnswer(DemoActivity.poll, 1);
      controller.preview(DemoActivity.wordClue);
      await tester.pumpAndSettle();
      final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
      await tester.tap(peek);
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('demo-activity-draft-wordClue'));
      await tester.enterText(field, 'banana');
      await tester.tap(
        find.byKey(const ValueKey('room-return-to-chat-composer')),
      );
      await tester.pumpAndSettle();
      expect(
        container
            .read(roomSessionProvider)
            .responseFor(DemoActivity.wordClue)
            .draft,
        'banana',
      );
      await tester.tap(find.byKey(const ValueKey('room-expand-activity')));
      await tester.pumpAndSettle();
      final switcher = find.byKey(const ValueKey('demo-room-switch-activity'));
      await tester.tap(switcher);
      await tester.pumpAndSettle();
      final selectedVote = find.byKey(const ValueKey('demo-poll-option-1'));
      await tester.ensureVisible(selectedVote);
      expect(
        find.descendant(of: selectedVote, matching: find.text('5')),
        findsOneWidget,
      );
      await tester.tap(switcher);
      await tester.pumpAndSettle();
      final compose = find.text('Submit guess');
      await tester.ensureVisible(compose);
      await tester.tap(compose);
      await tester.pumpAndSettle();
      expect(find.text('banana'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('room-return-to-chat-composer')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-expand-activity')));
      await tester.pumpAndSettle();
      final end = find.text('End preview');
      await tester.ensureVisible(end);
      await tester.tap(end);
      await tester.pumpAndSettle();
      final session = container.read(roomSessionProvider);
      expect(session.activities, [DemoActivity.poll]);
      expect(session.activityChoice, 1);
      expect(
        session.activityResponses.containsKey(DemoActivity.wordClue),
        false,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
