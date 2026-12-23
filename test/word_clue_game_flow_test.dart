import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/models/demo_word_clue.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  for (final width in [320.0, 390.0, 430.0]) {
    testWidgets('eight game speakers occupy one accessible row at ${width}dp', (
      tester,
    ) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: Size(width, 844),
      );
      final controller = container.read(roomSessionProvider.notifier);
      // Fill a local host fixture; no live participant or backend mutation.
      controller.leave();
      controller.join(
        const DemoRoom(
          'host-topic',
          'Vocabulary practice',
          'en',
          'Jilali',
          19,
          owned: true,
          stageOccupancy: 8,
          maxStageSeats: 8,
        ),
      );
      controller.preview(DemoActivity.wordClue);
      await tester.pumpAndSettle();
      final state = container.read(roomSessionProvider);
      expect(state.speakers, hasLength(8));
      final rects = [
        for (final speaker in state.speakers)
          tester.getRect(find.byKey(ValueKey('room-game-speaker-$speaker'))),
      ];
      expect(rects.map((rect) => rect.top).toSet(), hasLength(1));
      expect(
        rects.every((rect) => rect.left >= 0 && rect.right <= width),
        isTrue,
      );
      final roster = find.byKey(const ValueKey('room-game-stage-roster'));
      expect(tester.getSize(roster).height, greaterThanOrEqualTo(48));
      await tester.tap(roster);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate((w) => w is ParticipantStage && w.allSpeakers),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      controller.endPreview(DemoActivity.wordClue);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('room-game-stage-rail')), findsNothing);
      expect(
        find.byKey(ValueKey('preview-stage-speaker-${state.speakers.first}')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'word clue retries, keeps the comment draft, and advances only on host action',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(430, 932),
      );
      final controller = container.read(roomSessionProvider.notifier);
      controller.preview(DemoActivity.wordClue);
      controller.saveDraft('Keep conversation draft');
      await tester.pumpAndSettle();
      final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
      final hint = find.byKey(const ValueKey('word-clue-quick-hint'));
      expect(hint, findsOneWidget);
      await tester.tap(hint);
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).previewWordHints, 1);
      expect(find.bySemanticsLabel('Hidden word: b _ _ _ _ _'), findsOneWidget);
      await tester.tap(peek);
      await tester.pumpAndSettle();
      final input = find.byKey(const ValueKey('demo-activity-draft-wordClue'));
      final send = find.byKey(const ValueKey('room-send-comment'));
      await tester.enterText(input, 'grape');
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).previewWordMiss, isTrue);
      expect(
        container
            .read(roomSessionProvider)
            .responseFor(DemoActivity.wordClue)
            .answer,
        isEmpty,
      );
      expect(find.byType(WordClueFeedback), findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      await tester.enterText(input, 'banana');
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).previewWordSolved, isTrue);
      expect(container.read(roomSessionProvider).previewWordIndex, 0);
      expect(
        container.read(roomSessionProvider).draft,
        'Keep conversation draft',
      );
      await tester.tap(find.byKey(const ValueKey('word-clue-quick-next')));
      await tester.pumpAndSettle();
      final next = container.read(roomSessionProvider);
      expect(next.previewWordIndex, 1);
      expect(next.previewWordHints, 0);
      expect(next.previewWordMiss, isFalse);
      expect(next.responseFor(DemoActivity.wordClue).answer, isEmpty);
      expect(DemoWordClue.mask(next.previewWordIndex, 0), '_ _ _ _ _ _ _');
      expect(find.textContaining('borrow books'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
