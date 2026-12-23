import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/demo_activity_workspace.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  for (final activity in DemoActivity.values) {
    testWidgets(
      'play ${activity.name} on a small phone with native controls',
      (tester) async {
        final container = await openPreviewRoom(
          tester,
          'host-topic',
          size: const Size(320, 640),
        );
        final controller = container.read(roomSessionProvider.notifier);
        controller.preview(activity);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('demo-room-activity-peek')));
        await tester.pumpAndSettle();
        final workspace = find.byType(DemoActivityWorkspace);
        final isTextGame = [
          DemoActivity.wordClue,
          DemoActivity.hotSeat,
          DemoActivity.storyChain,
        ].contains(activity);
        if (!isTextGame) {
          expect(
            find.descendant(
              of: workspace,
              matching: find.byType(ActivityPromptCard),
            ),
            findsOneWidget,
          );
        }
        final session = container.read(roomSessionProvider);
        expect(session.responseFor(activity).choice, isNull);
        final options = isTextGame
            ? <String>[]
            : activity.options(tester.element(workspace));
        if (activity == DemoActivity.poll) {
          final a = find.byKey(const ValueKey('demo-poll-option-0'));
          final b = find.byKey(const ValueKey('demo-poll-option-1'));
          await tester.ensureVisible(a);
          await tester.tap(a);
          await tester.pumpAndSettle();
          final share = find.descendant(
            of: a,
            matching: find.byKey(const ValueKey('activity-vote-share')),
          );
          expect(
            tester.widget<LinearProgressIndicator>(share).value,
            closeTo(7 / 11, .0001),
          );
          await tester.ensureVisible(b);
          await tester.tap(b);
          await tester.pumpAndSettle();
          expect(
            container.read(roomSessionProvider).responseFor(activity).choice,
            1,
          );
          expect(
            tester.widget<LinearProgressIndicator>(share).value,
            closeTo(6 / 11, .0001),
          );
        } else if (options.isNotEmpty) {
          final choice = find.byKey(const ValueKey('activity-answer-1'));
          await tester.ensureVisible(choice);
          await tester.tap(choice);
          await tester.pumpAndSettle();
          expect(
            container.read(roomSessionProvider).responseFor(activity).choice,
            1,
          );
          expect(
            find.byType(ActivityRevealedAnswer),
            findsNWidgets(options.length),
          );
          if (activity == DemoActivity.quiz) {
            expect(
              find.text(
                'To break the ice is to make a first conversation feel easier.',
              ),
              findsOneWidget,
            );
          }
        } else {
          final field = find.byKey(
            ValueKey('demo-activity-draft-${activity.name}'),
          );
          await tester.ensureVisible(field);
          await tester.enterText(
            field,
            activity == DemoActivity.wordClue ? 'banana' : 'My contribution',
          );
          tester.view.viewInsets = const FakeViewPadding(bottom: 260);
          await tester.pumpAndSettle();
          expect(workspace, findsNothing);
          final send = find.byKey(const ValueKey('room-send-comment'));
          await tester.ensureVisible(send);
          await tester.tap(send);
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          expect(
            container.read(roomSessionProvider).responseFor(activity).answer,
            isNotEmpty,
          );
          await tester.tap(
            find.byKey(const ValueKey('demo-room-activity-peek')),
          );
          await tester.pumpAndSettle();
          expect(find.byType(ActivityRevealedAnswer), findsOneWidget);
        }
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('demo-room-activity-peek')));
        await tester.pumpAndSettle();
        expect(
          container.read(roomSessionProvider).responseFor(activity).choice !=
                  null ||
              container
                  .read(roomSessionProvider)
                  .responseFor(activity)
                  .answer
                  .isNotEmpty,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }
}
