import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  testWidgets('all six games remain accessible in the 320dp room', (
    tester,
  ) async {
    final container = await openPreviewRoom(
      tester,
      'host-topic',
      size: const Size(320, 844),
    );
    final controller = container.read(roomSessionProvider.notifier);
    controller.saveDraft('An unsent comment');
    for (final game in DemoActivity.values) {
      controller.preview(game);
      await tester.pumpAndSettle();
      final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
      expect(peek, findsOneWidget, reason: game.name);
      expect(
        find.byKey(const ValueKey('room-game-stage-single-row')),
        findsOneWidget,
      );
      if ([
        DemoActivity.quiz,
        DemoActivity.twoTruths,
        DemoActivity.poll,
      ].contains(game)) {
        final contained = find.byKey(const ValueKey('room-contained-activity'));
        final inlineKey = game == DemoActivity.poll
            ? 'room-inline-poll-option-0'
            : 'room-inline-game-option-0';
        final inline = contained.evaluate().isNotEmpty;
        if (game == DemoActivity.poll) {
          expect(inline, isTrue, reason: 'Short poll choices fit directly');
        }
        if (!inline) {
          // Long choices may need the full workspace, especially with large
          // text or wide glyphs. The header offers this in one tap.
          await tester.tap(peek);
          await tester.pumpAndSettle();
        }
        final answer = find.byKey(
          ValueKey(
            inline
                ? inlineKey
                : game == DemoActivity.poll
                ? 'demo-poll-option-0'
                : 'activity-answer-0',
          ),
        );
        expect(answer, findsOneWidget, reason: game.name);
        if (inline) {
          expect(
            find.descendant(of: contained, matching: answer),
            findsOneWidget,
            reason: game.name,
          );
        }
        expect(tester.getSize(answer).height, greaterThanOrEqualTo(48));
        await tester.ensureVisible(answer);
        await tester.tap(answer);
        await tester.pumpAndSettle();
        expect(container.read(roomSessionProvider).responseFor(game).choice, 0);
        if (!inline) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      } else {
        if (game == DemoActivity.wordClue) {
          final guess = find.byKey(const ValueKey('word-clue-guess-action'));
          expect(guess, findsOneWidget);
          expect(tester.getSize(guess).shortestSide, greaterThanOrEqualTo(48));
          expect(find.byType(WordClueBoard), findsOneWidget);
          await tester.tap(guess);
        } else {
          await tester.tap(peek);
        }
        await tester.pumpAndSettle();
        final input = find.byKey(ValueKey('demo-activity-draft-${game.name}'));
        expect(input, findsOneWidget);
        await tester.enterText(input, 'My contribution');
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('room-return-to-chat-composer')),
        );
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull, reason: game.name);
      expect(container.read(roomSessionProvider).draft, 'An unsent comment');
      controller.endPreview(game);
      await tester.pumpAndSettle();
    }
  });
}
