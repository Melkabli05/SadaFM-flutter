import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_room_dock.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  for (final (width, scale, direction) in [
    (320.0, 1.5, TextDirection.ltr),
    (320.0, 1.5, TextDirection.rtl),
    (390.0, 1.0, TextDirection.ltr),
  ]) {
    testWidgets(
      'room composer stays compact and labeled at ${width.toInt()}dp ($direction)',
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
        final mic = find.byTooltip('Unmute');
        final tools = find.byTooltip('Comment tools');
        final send = find.byTooltip('Send comment');
        final reaction = find.byTooltip('React to the room');
        final micX = tester.getCenter(mic).dx;
        expect(tester.getSize(dock).height, lessThanOrEqualTo(60));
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
          'room-return-to-audience',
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
