import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/primary_action.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_return_bar.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'native primary room actions preserve their label and disable during work',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        var submissions = 0;
        var busy = false;
        late StateSetter update;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(platform),
            theme: SadaTheme.build(Brightness.dark, platform: platform),
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2),
                  disableAnimations: true,
                ),
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: StatefulBuilder(
                      builder: (context, setState) {
                        update = setState;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SadaPrimaryAction(
                              label: 'ابدأ النشاط',
                              busy: busy,
                              onPressed: () {
                                submissions++;
                                update(() => busy = true);
                              },
                            ),
                            const SizedBox(height: 8),
                            RoomReturnAction(
                              icon: Icons.mic,
                              tooltip: 'Mute',
                              active: true,
                              onPressed: () {},
                            ),
                            RoomReturnAction(
                              icon: Icons.call_end_outlined,
                              tooltip: 'Leave room',
                              destructive: true,
                              onPressed: () {},
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final primary = find.byType(SadaPrimaryAction);
        expect(tester.getSize(primary).height, greaterThanOrEqualTo(56));
        if (platform == TargetPlatform.iOS) {
          expect(
            find.descendant(
              of: primary,
              matching: find.byType(CupertinoButton),
            ),
            findsOneWidget,
          );
          expect(find.byType(CupertinoButton), findsNWidgets(3));
        } else {
          expect(
            find.descendant(of: primary, matching: find.byType(FilledButton)),
            findsOneWidget,
          );
          expect(
            tester
                .widgetList<IconButton>(find.byType(IconButton))
                .first
                .isSelected,
            isTrue,
          );
        }
        await tester.tap(find.text('ابدأ النشاط'));
        await tester.pumpAndSettle();
        expect(find.text('ابدأ النشاط'), findsOneWidget);
        await tester.tap(find.text('ابدأ النشاط'), warnIfMissed: false);
        expect(submissions, 1);
        expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
        expect(tester.takeException(), isNull);
        update(() => busy = false);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.hourglass_empty), findsNothing);
      }
    },
  );
  testWidgets(
    'iOS activity answers have native press and confirmed selection',
    (tester) async {
      var selected = false;
      final option = find.byKey(const ValueKey('poll-choice'));
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(
            Brightness.light,
            platform: TargetPlatform.iOS,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) => ActivityAnswerOption.poll(
                optionKey: const ValueKey('poll-choice'),
                text: 'Practice conversation',
                selected: selected,
                count: selected ? 7 : 6,
                onPressed: selected
                    ? null
                    : () => update(() => selected = true),
              ),
            ),
          ),
        ),
      );
      final button = find.descendant(
        of: option,
        matching: find.byType(CupertinoButton),
      );
      expect(button, findsOneWidget);
      expect(tester.getSize(option).height, greaterThanOrEqualTo(48));
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoButton>(button).onPressed, isNull);
      expect(tester.widget<Semantics>(option).properties.selected, isTrue);
      expect(find.text('7'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
