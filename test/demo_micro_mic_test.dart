import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  testWidgets(
    'compact invitation reflows at 320 dp and 200% Arabic text, then expires',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final seconds = ValueNotifier(12);
      addTearDown(seconds.dispose);
      var accepted = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.highContrastDark.copyWith(
            platform: defaultTargetPlatform,
          ),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: ValueListenableBuilder<int>(
                valueListenable: seconds,
                builder: (context, value, _) => MicroMicInvitationCard(
                  seconds: value,
                  compact: true,
                  inviter: 'محمد',
                  onDetails: () {},
                  onAccept: () => accepted = true,
                  onPass: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final accept = find.byKey(const ValueKey('room-micro-mic-accept'));
      final pass = find.byKey(const ValueKey('room-micro-mic-pass'));
      final details = find.byKey(
        const ValueKey('room-micro-mic-invite-details'),
      );
      final countdown = find.byKey(
        const ValueKey('room-micro-mic-invite-countdown'),
      );
      for (final control in [accept, pass, details]) {
        expect(control.hitTestable(), findsOneWidget);
        expect(tester.getSize(control).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getRect(accept).top,
        greaterThanOrEqualTo(tester.getRect(countdown).bottom),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(accept);
      expect(accepted, isTrue);

      seconds.value = 0;
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('room-micro-mic-invite-expired')),
        findsOneWidget,
      );
      expect(accept, findsNothing);
      expect(pass, findsNothing);
      expect(details, findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'preview Micro-Mic accepts muted and soft expiry keeps the seat',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'micro-mic',
        size: const Size(320, 568),
      );
      RoomController controller() =>
          container.read(roomSessionProvider.notifier);
      final field = find.byKey(
        const ValueKey('preview-room-comment-micro-mic'),
      );
      await tester.enterText(field, 'My draft');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(find.textContaining('s left'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Accept Micro-Mic invitation'));
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).onStage, isTrue);
      expect(container.read(roomSessionProvider).muted, isTrue);
      expect(find.byTooltip('Unmute').hitTestable(), findsOneWidget);
      expect(tester.getRect(field).bottom, lessThanOrEqualTo(308));
      await tester.tap(find.byTooltip('Unmute'));
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Your short turn is up.'), findsOneWidget);
      expect(container.read(roomSessionProvider).muted, isFalse);
      expect(container.read(roomSessionProvider).onStage, isTrue);
      await tester.tap(find.byTooltip('Add 30 seconds'));
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).microMicTurnSeconds, 30);
      expect(container.read(roomSessionProvider).draft, 'My draft');
      controller().leaveStage();
      await tester.pumpAndSettle();
      expect(container.read(roomSessionProvider).microMicTurnSeconds, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('expired preview invitation cannot move a listener onto stage', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'micro-mic');
    await tester.pump(const Duration(seconds: 45));
    expect(find.text('Micro-Mic invitation expired.'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
    container.read(roomSessionProvider.notifier).respondToPreviewMicroMic(true);
    expect(container.read(roomSessionProvider).onStage, isFalse);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Micro-Mic invitation expired.'), findsNothing);
  });

  testWidgets('passing a preview invitation keeps the viewer listening', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'micro-mic');
    await tester.tap(find.text('Pass'));
    await tester.pumpAndSettle();
    expect(container.read(roomSessionProvider).onStage, isFalse);
    expect(container.read(roomSessionProvider).microMicInviteSeconds, isNull);
  });

  testWidgets('preview hosts edit settings locally and confirm ending', (
    tester,
  ) async {
    final container = await openPreviewRoom(tester, 'quiet-solo');
    final menu = find.byKey(const ValueKey('preview-host-menu'));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Room settings'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('room-settings-title')),
      'Offline practice',
    );
    final save = find.byKey(const ValueKey('room-settings-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Offline practice'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('End room for everyone'));
    await tester.pumpAndSettle();
    expect(find.text('End this room?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(roomSessionProvider).room?.id, 'quiet-solo');
    expect(tester.takeException(), isNull);
  });
}
