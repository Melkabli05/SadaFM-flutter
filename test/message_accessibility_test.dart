import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_correction_card.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_bubble_frame.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_surface.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'message actions remain reachable in $platform Arabic large text',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var taps = 0;
        void activate() => taps++;
        await tester.pumpWidget(
          MaterialApp(
            theme: SadaTheme.build(
              Brightness.dark,
              platform: platform,
              highContrast: true,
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
              body: SingleChildScrollView(
                child: Center(
                  child: SizedBox(
                    width: 220,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LanguageCorrectionCard(
                          original: 'ذهبتو إلى المتجر',
                          corrected: 'ذهبت إلى المتجر',
                          onAccept: activate,
                          onDismiss: activate,
                        ),
                        ChatReplyQuote(text: 'أ', onTap: activate),
                        RoomCommentQuoteButton(
                          preview: 'أ',
                          onPressed: activate,
                        ),
                        SadaReactionChip(
                          emoji: '👍',
                          count: 1,
                          selected: true,
                          scale: const AlwaysStoppedAnimation(1.0),
                          onPressed: activate,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(LanguageCorrectionCard));
        final strings = AppLocalizations.of(context)!;
        final accept = find.ancestor(
          of: find.text(strings.accept),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton),
        );
        final targets = [
          accept,
          find.widgetWithText(TextButton, strings.decline),
          find.byTooltip(strings.dmOpenOriginal),
          find.byTooltip(strings.roomJumpToOriginal),
          find.byType(InputChip),
        ];
        for (final target in targets) {
          expect(target, findsOneWidget);
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          expect(tester.getSize(target).shortestSide, greaterThanOrEqualTo(48));
          await tester.tap(target);
          await tester.pumpAndSettle();
        }
        expect(taps, targets.length);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
