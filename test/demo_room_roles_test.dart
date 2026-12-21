import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';

Future<ProviderContainer> _openRoom(
  WidgetTester tester,
  String id, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SadaApp.preview(),
    ),
  );
  container
      .read(roomSessionProvider.notifier)
      .join(demoRooms.singleWhere((room) => room.id == id));
  container.read(routerProvider).go('/room/$id');
  await tester.pumpAndSettle();
  return container;
}

void main() {
  for (final size in [const Size(390, 844), const Size(1024, 900)]) {
    for (final (id, host) in [
      ('english', false),
      ('long-title', false),
      ('full-stage', false),
      ('host-listening', true),
    ]) {
      testWidgets(
        'demo launch follows room ownership in $id at ${size.width}',
        (tester) async {
          final container = await _openRoom(tester, id, size: size);
          final selector = find.byKey(const ValueKey('room-dock-games'));
          expect(selector.hitTestable(), host ? findsOneWidget : findsNothing);
          final controller = container.read(roomSessionProvider.notifier);
          if (host) {
            await tester.tap(selector);
            await tester.pumpAndSettle();
            expect(find.text('Start an activity'), findsOneWidget);
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
          }
          final previous = container.read(roomSessionProvider).activity;
          controller.preview(DemoActivity.storyChain);
          await tester.pumpAndSettle();
          expect(
            container.read(roomSessionProvider).activity,
            host ? DemoActivity.storyChain : previous,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('demo shows one scripted speaker, not an unmuted microphone', (
    tester,
  ) async {
    final container = await _openRoom(tester, 'english');
    final visibleRings = tester
        .widgetList<RoomSpeakingRing>(find.byType(RoomSpeakingRing))
        .where((ring) => ring.speaking);
    expect(visibleRings, hasLength(1));
    final speakingAvatar = visibleRings.single.child as PersonAvatar;
    expect(speakingAvatar.name, 'Chadia');
    expect(container.read(roomSessionProvider).room!.viewer, isNot('Chadia'));
  });

  testWidgets('host can listen, keep host controls, and join stage muted', (
    tester,
  ) async {
    final container = await _openRoom(tester, 'host-listening');
    expect(find.text('Join the stage'), findsNothing);
    expect(find.byTooltip('Join the stage'), findsOneWidget);
    expect(find.byTooltip('Raise hand'), findsNothing);
    final audience = find.byTooltip('View all listeners');
    await tester.tap(audience);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Jilali'),
      ),
      findsOneWidget,
    );
    expect(find.text('Host'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('preview-host-menu')));
    await tester.pumpAndSettle();
    expect(find.text('End room for everyone'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Join the stage'));
    await tester.pumpAndSettle();
    final session = container.read(roomSessionProvider);
    expect(session.speakers, contains(session.room!.host));
    expect(session.listeners, isNot(contains(session.room!.host)));
    expect(session.speakers.length + session.listeners.length, 16);
    expect(find.byTooltip('Unmute'), findsOneWidget);
    expect(find.byTooltip('Back to audience'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(390, 844), const Size(1024, 900)]) {
    testWidgets('join and return keep the room and draft at ${size.width}', (
      tester,
    ) async {
      final container = await _openRoom(tester, 'arabic-topic', size: size);
      final join = find.byTooltip('Join the stage');
      expect(find.text('Join the stage'), findsNothing);
      expect(join.hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: join,
          matching: find.byIcon(Icons.arrow_circle_up_outlined),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(join).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).onStage, isTrue);
      expect(container.read(roomSessionProvider).muted, isTrue);
      final mic = find.byTooltip('Unmute');
      final audience = find.byTooltip('Back to audience');
      expect(mic.hitTestable(), findsOneWidget);
      expect(
        tester.getCenter(mic).dx - tester.getCenter(audience).dx,
        greaterThan(120),
      );
      await tester.tap(mic);
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).onStage, isTrue);
      expect(container.read(roomSessionProvider).muted, isFalse);
      final field = find.byKey(
        const ValueKey('preview-room-comment-arabic-topic'),
      );
      await tester.enterText(field, 'Keep this room draft');
      await tester.pumpAndSettle();
      final back = find.byTooltip('Back to audience');
      expect(back.hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: back,
          matching: find.byIcon(Icons.arrow_circle_down_outlined),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('room-return-to-audience')))
            .shortestSide,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(back);
      await tester.pumpAndSettle();
      final session = container.read(roomSessionProvider);
      expect(session.room?.id, 'arabic-topic');
      expect(session.onStage, isFalse);
      expect(session.muted, isTrue);
      expect(session.draft, 'Keep this room draft');
      expect(join, findsOneWidget);
      expect(back, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the room exit menu still offers a safe stage-only action', (
    tester,
  ) async {
    final container = await _openRoom(tester, 'english');
    final exit = find.byKey(const ValueKey('preview-guest-menu'));
    await tester.tap(exit);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave room'));
    await tester.pumpAndSettle();
    final menu = find.byType(BottomSheet);
    expect(
      find.descendant(of: menu, matching: find.text('Leave room')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: menu, matching: find.text('Back to audience')),
    );
    await tester.pumpAndSettle();
    final session = container.read(roomSessionProvider);
    expect(session.room?.id, 'english');
    expect(session.onStage, isFalse);
    expect(session.muted, isTrue);
    expect(find.byTooltip('Raise hand'), findsOneWidget);
  });

  testWidgets('ordinary listener raises a hand even in a full room', (
    tester,
  ) async {
    final container = await _openRoom(tester, 'full-stage');
    expect(find.byTooltip('Raise hand'), findsOneWidget);
    expect(find.text('Join the stage'), findsNothing);
    await tester.tap(find.byTooltip('Raise hand'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Lower hand'), findsOneWidget);
    expect(container.read(roomSessionProvider).speakers.length, 12);
    expect(container.read(roomSessionProvider).onStage, isFalse);
    await tester.tap(find.byTooltip('Lower hand'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Raise hand'), findsOneWidget);
  });

  testWidgets('moderator sees a disabled stage action at capacity', (
    tester,
  ) async {
    final container = await _openRoom(tester, 'long-title');
    final control = tester.widget<RoomParticipationButton>(
      find.byType(RoomParticipationButton),
    );
    expect(control.label, 'Stage is full');
    expect(control.onPressed, isNull);
    expect(find.byTooltip('Raise hand'), findsNothing);
    container.read(roomSessionProvider.notifier).joinStage();
    expect(container.read(roomSessionProvider).onStage, isFalse);
  });

  testWidgets('accepting a stage invitation starts muted', (tester) async {
    final container = await _openRoom(tester, 'spanish');
    await tester.tap(find.byKey(const ValueKey('room-stage-invite-join')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Unmute'), findsOneWidget);
    expect(container.read(roomSessionProvider).invited, isFalse);
    expect(container.read(roomSessionProvider).onStage, isTrue);
  });

  testWidgets('personalized invitation fits on a compact tablet', (
    tester,
  ) async {
    await _openRoom(tester, 'spanish');
    tester.view.physicalSize = const Size(768, 820);
    await tester.pumpAndSettle();
    final dialog = find.byKey(const ValueKey('room-stage-invitation'));
    expect(find.text('Lina invited you to speak'), findsOneWidget);
    expect(find.text('You’ll join muted.'), findsOneWidget);
    expect(find.text('Join stage'), findsOneWidget);
    final avatar = tester.widget<PersonAvatar>(
      find.descendant(of: dialog, matching: find.byType(PersonAvatar)),
    );
    expect(avatar.name, 'Lina');
    expect(avatar.imageUrl, startsWith('asset:'));
    expect(find.text('Decline'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a demo stage invite expires after 60s without seating anyone', (
    tester,
  ) async {
    final container = await _openRoom(tester, 'spanish');
    expect(find.text('60s left'), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('room-stage-invitation')), findsNothing);
    expect(find.byTooltip('Raise hand'), findsOneWidget);
    final session = container.read(roomSessionProvider);
    expect(session.invited, isFalse);
    expect(session.onStage, isFalse);
    expect(session.muted, isTrue);
  });

  testWidgets('declining a stage invitation keeps listening available', (
    tester,
  ) async {
    final container = await _openRoom(tester, 'spanish');
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Raise hand'), findsOneWidget);
    expect(container.read(roomSessionProvider).invited, isFalse);
    expect(container.read(roomSessionProvider).onStage, isFalse);
  });
}
