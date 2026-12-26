import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_room_dock.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('activity access survives drafts and keyboard on $platform', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final draft = RoomMentionController();
      addTearDown(draft.dispose);
      final keyboard = ValueNotifier(false);
      addTearDown(keyboard.dispose);
      var opens = 0;
      const fieldKey = ValueKey('activity-dock-editor');
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(Brightness.light, platform: platform),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ValueListenableBuilder(
                valueListenable: keyboard,
                builder: (_, open, _) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LiveRoomDock(
                    fieldKey: fieldKey,
                    controller: draft,
                    keyboardOpen: open,
                    onSend: () {},
                    onStage: true,
                    muted: true,
                    handRaised: false,
                    onToggleMic: () {},
                    onToggleHand: () {},
                    onOpenGames: () => opens++,
                    onOpenGif: () {},
                    onOpenReactions: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final activity = find.byKey(const ValueKey('room-dock-games'));
      final mic = find.byKey(const ValueKey('room-dock-mic'));
      final send = find.byKey(const ValueKey('room-send-comment'));
      final field = find.byKey(fieldKey);
      expect(activity.hitTestable(), findsOneWidget);
      final micX = tester.getCenter(mic).dx;
      await tester.enterText(field, 'Keep this draft');
      await tester.pumpAndSettle();
      expect(activity.hitTestable(), findsOneWidget);
      expect(send.hitTestable(), findsOneWidget);
      expect(tester.getCenter(mic).dx, micX);
      await tester.tap(activity);
      expect(opens, 1);
      expect(draft.text, 'Keep this draft');

      // A tight keyboard viewport uses the existing anchored menu; also
      // exercise the narrow layout without a keyboard.
      for (final (width, open) in [(390.0, true), (320.0, false)]) {
        tester.view.physicalSize = Size(width, 844);
        keyboard.value = open;
        await tester.pumpAndSettle();
        expect(activity, findsNothing);
        expect(send.hitTestable(), findsOneWidget);
        expect(mic.hitTestable(), findsOneWidget);
        final tools = find.byKey(const ValueKey('room-comment-tools'));
        await tester.tap(tools);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start an activity'));
        await tester.pumpAndSettle();
        expect(draft.text, 'Keep this draft');
      }
      expect(opens, 3);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (width, scale, direction, platform) in [
    (320.0, 1.5, TextDirection.ltr, TargetPlatform.android),
    (320.0, 1.5, TextDirection.ltr, TargetPlatform.iOS),
    (320.0, 1.5, TextDirection.rtl, TargetPlatform.android),
    (320.0, 2.0, TextDirection.rtl, TargetPlatform.iOS),
    (390.0, 1.0, TextDirection.ltr, TargetPlatform.android),
    (390.0, 1.0, TextDirection.ltr, TargetPlatform.iOS),
  ]) {
    testWidgets(
      'room composer stays compact and labeled at ${width.toInt()}dp ($direction, $platform)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final draft = RoomMentionController();
        addTearDown(draft.dispose);
        final focus = FocusNode();
        addTearDown(focus.dispose);
        const fieldKey = ValueKey('editor');
        var sends = 0;
        var reactions = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: SadaTheme.build(Brightness.light, platform: platform),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true,
                ),
                child: Directionality(
                  textDirection: direction,
                  child: Scaffold(
                    body: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: LiveRoomDock(
                          fieldKey: fieldKey,
                          controller: draft,
                          focusNode: focus,
                          keyboardOpen: true,
                          onSend: () => sends++,
                          onStage: true,
                          muted: true,
                          handRaised: false,
                          onToggleMic: () {},
                          onToggleHand: () {},
                          onReturnToAudience: () {},
                          onOpenGif: () {},
                          onOpenReactions: () => reactions++,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final field = find.byKey(fieldKey);
        final dock = find.byKey(const ValueKey('live-room-dock'));
        final mic = find.byKey(const ValueKey('room-dock-mic'));
        final tools = find.byTooltip('Comment tools');
        final send = find.byKey(const ValueKey('room-send-comment'));
        final reaction = find.byKey(const ValueKey('room-reaction-shortcut'));
        final micX = tester.getCenter(mic).dx;
        final ios = platform == TargetPlatform.iOS;
        final foldedReturn = width < 360;
        final returnAction = find.byKey(
          const ValueKey('room-return-to-audience'),
        );
        expect(returnAction, foldedReturn ? findsNothing : findsOneWidget);
        expect(tester.widget<TextField>(field).style?.fontSize, ios ? 15 : 14);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('room-dock-mic')),
            matching: find.byType(CupertinoButton),
          ),
          ios ? findsOneWidget : findsNothing,
        );
        expect(
          tester.getSize(dock).height,
          lessThanOrEqualTo(scale > 1.5 ? 72 : 60),
        );
        expect(tools, findsOneWidget);
        expect(reaction.hitTestable(), findsOneWidget);
        expect(find.text('Choose a GIF'), findsNothing);
        expect(send, findsNothing);

        await tester.enterText(field, 'Hi');
        await tester.pumpAndSettle();
        expect(tester.getSize(dock).height, lessThanOrEqualTo(88));
        expect(tester.getCenter(mic).dx, micX);
        expect(tester.getSize(field).width, greaterThanOrEqualTo(width - 174));
        for (final key in [
          'room-dock-mic',
          'room-send-comment',
          if (!foldedReturn) 'room-return-to-audience',
          'room-reaction-shortcut',
        ]) {
          expect(
            tester.getSize(find.byKey(ValueKey(key))).shortestSide,
            greaterThanOrEqualTo(48),
          );
        }
        expect(micX, greaterThan(tester.getCenter(send).dx));
        expect(tester.getSize(tools).shortestSide, greaterThanOrEqualTo(48));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        if (ios) {
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        await tester.tap(reaction);
        expect(reactions, 1);
        await tester.enterText(field, 'Hi @');
        await tester.pumpAndSettle();
        expect(draft.activeMention?.query, '');
        expect(focus.hasFocus, isTrue);
        await tester.tap(tools);
        await tester.pumpAndSettle();
        expect(find.text('Choose a GIF').hitTestable(), findsOneWidget);
        expect(
          find.text('Back to audience').hitTestable(),
          foldedReturn ? findsOneWidget : findsNothing,
        );
        expect(find.text('Hide keyboard').hitTestable(), findsOneWidget);
        expect(find.text('React to the room'), findsNothing);
        expect(find.text('Mention a participant'), findsNothing);
        await tester.tap(find.text('Hide keyboard'));
        await tester.pumpAndSettle();
        expect(focus.hasFocus, isFalse);
        expect(draft.text, 'Hi @');
        expect(sends, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
