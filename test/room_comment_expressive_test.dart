import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_surface.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  for (final reduceMotion in [false, true]) {
    testWidgets(
      'room actions stay sized and honor Reduce Motion: $reduceMotion',
      (tester) async {
        var sends = 0;
        var quotes = 0;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: SadaTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
            home: Scaffold(
              body: SizedBox(
                width: 240,
                child: Column(
                  children: [
                    const RoomCommentBubble(
                      continued: true,
                      child: Text('تعليق'),
                    ),
                    RoomCommentQuoteButton(
                      preview: 'تعليق سابق',
                      onPressed: () => quotes++,
                    ),
                    RoomCommentSendButton(onSend: () => sends++),
                  ],
                ),
              ),
            ),
          ),
        );
        final bubble = find.descendant(
          of: find.byType(RoomCommentBubble),
          matching: find.byType(Material),
        );
        final material = tester.widget<Material>(bubble);
        final corners = material.borderRadius!.resolve(TextDirection.rtl);
        expect(corners.topRight.x, lessThan(corners.topLeft.x));
        final action = find.byKey(const ValueKey('room-send-comment'));
        final button = tester.widget<IconButton>(action);
        expect(tester.getSize(action), const Size(48, 48));
        expect(button.style!.shapeVariant, ButtonShapeVariant.round);
        expect(button.style!.sizeVariant, ButtonSizeVariant.small);
        expect(button.style!.shape, isNull);
        expect(
          button.style!.animationDuration,
          reduceMotion ? Duration.zero : SadaMotion.fast,
        );
        final quote = find.byType(RoomCommentQuoteButton);
        expect(tester.getSize(quote).height, greaterThanOrEqualTo(48));
        await tester.tap(quote);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(quotes, 1);
        expect(sends, 1);
        expect(tester.getSize(action), const Size(48, 48));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
