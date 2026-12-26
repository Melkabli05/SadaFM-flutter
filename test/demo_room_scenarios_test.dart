import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';

Future<ProviderContainer> openPreviewRoom(
  WidgetTester tester,
  String id, {
  Size size = const Size(390, 844),
  GlobalKey? captureKey,
  Locale? locale,
  ThemeMode? themeMode,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  if (locale != null) {
    container.read(localeProvider.notifier).select(locale);
  }
  if (themeMode != null) {
    container.read(themeProvider.notifier).select(themeMode);
  }
  final app = UncontrolledProviderScope(
    container: container,
    child: const SadaApp.preview(),
  );
  await tester.pumpWidget(
    captureKey == null ? app : RepaintBoundary(key: captureKey, child: app),
  );
  container
      .read(roomSessionProvider.notifier)
      .join(demoRooms.singleWhere((room) => room.id == id));
  container.read(routerProvider).go('/room/$id');
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('preview audience search survives promotion and keyboard', (
    tester,
  ) async {
    final container = await openPreviewRoom(
      tester,
      'host-listening',
      size: const Size(390, 844),
    );
    final controller = container.read(roomSessionProvider.notifier);
    await tester.tap(find.byTooltip('View all listeners'));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('preview-audience-search'));
    expect(search, findsOneWidget);
    await tester.enterText(search, 'Jilali');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    final editor = tester.widget<TextFormField>(search).controller;
    expect(
      find.byKey(const ValueKey('preview-audience-member-Jilali')),
      findsOneWidget,
    );
    controller.joinStage();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('preview-audience-member-Jilali')),
      findsNothing,
    );
    expect(find.text('No matching room participants'), findsOneWidget);
    expect(tester.widget<TextFormField>(search).controller, same(editor));
    expect(editor!.text, 'Jilali');
    expect(container.read(roomSessionProvider).onStage, isTrue);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(editor.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo poll keeps the selected vote and permits changing it', (
    tester,
  ) async {
    final container = await openPreviewRoom(
      tester,
      'full-stage',
      size: const Size(320, 568),
    );
    final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
    await tester.tap(peek);
    await tester.pumpAndSettle();
    final a = find.byKey(const ValueKey('demo-poll-option-0'));
    final b = find.byKey(const ValueKey('demo-poll-option-1'));
    await tester.tap(a);
    await tester.pumpAndSettle();
    expect(find.descendant(of: a, matching: find.text('7')), findsOneWidget);
    expect(container.read(roomSessionProvider).activityChoice, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // The vote is visible directly in the contained poll even at 320dp.
    final inlineVote = find.byKey(const ValueKey('room-inline-poll-option-0'));
    expect(
      find.descendant(of: inlineVote, matching: find.text('7')),
      findsOneWidget,
    );
    expect(find.text('Answer submitted'), findsNothing);
    await tester.tap(peek);
    await tester.pumpAndSettle();
    expect(find.descendant(of: a, matching: find.text('7')), findsOneWidget);
    await tester.tap(b);
    await tester.pumpAndSettle();
    expect(find.descendant(of: a, matching: find.text('6')), findsOneWidget);
    expect(find.descendant(of: b, matching: find.text('5')), findsOneWidget);
    expect(container.read(roomSessionProvider).activityChoice, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo quiz reveals answers and cannot be answered twice', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'long-title');
    final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
    await tester.tap(peek);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('activity-answer-1')));
    await tester.pumpAndSettle();
    final reveal = tester.widgetList<ActivityRevealedAnswer>(
      find.byType(ActivityRevealedAnswer),
    );
    expect(
      reveal.where((option) => option.correct).single.text,
      'Break the ice',
    );
    expect(
      reveal.where((option) => option.chosenWrong).single.text,
      'Hit the road',
    );
    container
        .read(roomSessionProvider.notifier)
        .chooseActivityAnswer(DemoActivity.quiz, 0);
    expect(container.read(roomSessionProvider).activityChoice, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(peek);
    await tester.pumpAndSettle();
    expect(find.byType(ActivityRevealedAnswer), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'host word clue preserves draft while reopening and submits locally',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(320, 568),
      );
      container
          .read(roomSessionProvider.notifier)
          .preview(DemoActivity.wordClue);
      await tester.pumpAndSettle();
      final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
      await tester.tap(peek);
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('demo-activity-draft-wordClue'));
      await tester.enterText(field, 'banana');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(peek);
      await tester.pumpAndSettle();
      expect(find.text('banana'), findsOneWidget);
      await tester.tap(find.byTooltip('Submit guess'));
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).activityAnswer, 'banana');
      expect(find.text('banana'), findsOneWidget);
      await tester.tap(peek);
      await tester.pumpAndSettle();
      expect(find.byType(ActivityRevealedAnswer), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (id, capacity) in [
    ('english', 8),
    ('long-title', 10),
    ('full-stage', 12),
  ]) {
    testWidgets(
      'preview $capacity-seat roster and draft fit compact keyboard',
      (tester) async {
        final container = await openPreviewRoom(
          tester,
          id,
          size: const Size(320, 568),
        );
        final session = container.read(roomSessionProvider);
        expect(session.speakers, hasLength(capacity));
        final field = find.byKey(ValueKey('preview-room-comment-$id'));
        final editor = tester.widget<TextField>(field).controller;
        await tester.enterText(field, 'My unsent draft');
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        expect(tester.getRect(field).bottom, lessThanOrEqualTo(308));
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('More actions'));
        await tester.pumpAndSettle();
        final open = find.text('See all speakers');
        expect(open, findsOneWidget);
        await tester.tap(open);
        await tester.pumpAndSettle();
        final roster = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byWidgetPredicate(
            (widget) => widget is ParticipantStage && widget.allSpeakers,
          ),
        );
        expect(roster, findsOneWidget);
        expect(
          find.descendant(
            of: roster,
            matching: find.byKey(
              ValueKey('preview-stage-speaker-${session.speakers.last}'),
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: roster,
            matching: find.text('On stage · $capacity/$capacity'),
          ),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View all listeners'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text(session.listeners.first),
          ),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).controller, same(editor));
        expect(container.read(roomSessionProvider).draft, 'My unsent draft');
        expect(container.read(roomSessionProvider).room?.id, id);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'dense demo identifies the scripted hidden speaker without reordering seats',
    (tester) async {
      final container = await openPreviewRoom(tester, 'full-stage');
      final first = find.byKey(const ValueKey('room-game-speaker-Omar'));
      final last = find.byKey(const ValueKey('preview-stage-speaker-Karim'));
      expect(first, findsOneWidget);
      expect(last, findsNothing);
      expect(find.text('+4'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('room-game-hidden-speaking')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Karim, Speaking')), findsOneWidget);
      final position = tester.getTopLeft(first);
      await tester.tap(find.byKey(const ValueKey('room-game-stage-roster')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(BottomSheet), matching: last),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(first), position);
      expect(container.read(roomSessionProvider).speakers.last, 'Karim');
      expect(tester.takeException(), isNull);
    },
  );
}
