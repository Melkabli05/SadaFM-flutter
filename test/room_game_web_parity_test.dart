import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  testWidgets(
    'timer shows confirmed elapsed progress and never resets at zero',
    (tester) async {
      var now = 1000;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ActivityCountdown(
              startedAt: 1000,
              endsAt: 61000,
              now: () => now,
            ),
          ),
        ),
      );
      expect(find.text('1:00'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        1,
      );
      now = 31000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:30'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        .5,
      );
      now = 61000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:00'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0,
      );
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('0:00'), findsOneWidget);
    },
  );

  testWidgets(
    'demo score opens the game-specific leaderboard without expand arrows or lost draft',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(390, 844),
      );
      final controller = container.read(roomSessionProvider.notifier);
      controller.saveDraft('keep my comment');
      controller.preview(DemoActivity.quiz);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.open_in_full), findsNothing);
      expect(find.byType(ActivityCountdown), findsOneWidget);
      controller.chooseActivityAnswer(
        DemoActivity.quiz,
        DemoActivity.quiz.correctChoice!,
      );
      await tester.pumpAndSettle();
      final standings = find.byKey(const ValueKey('room-activity-standings'));
      expect(standings, findsOneWidget);
      expect(tester.getSize(standings).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(standings);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('room-standings-podium')),
        findsOneWidget,
      );
      expect(find.text('Room standings'), findsOneWidget);
      expect(
        container
            .read(roomSessionProvider)
            .previewStandings
            .forMode(RoomStandingMode.quiz)
            .singleWhere(
              (row) =>
                  row.userId ==
                  container.read(roomSessionProvider).room!.viewer,
            )
            .points,
        60,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).draft, 'keep my comment');
      controller.endPreview(DemoActivity.quiz);
      expect(
        container.read(roomSessionProvider).previewStandings.isEmpty,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'word countdown follows the composer on a small keyboard-open room',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(320, 640),
      );
      final controller = container.read(roomSessionProvider.notifier);
      controller.preview(DemoActivity.wordClue);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('demo-room-activity-peek')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 270);
      await tester.pumpAndSettle();
      expect(find.byType(ActivityCountdown), findsOneWidget);
      expect(
        find.byKey(const ValueKey('demo-activity-draft-wordClue')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
    },
  );
}
