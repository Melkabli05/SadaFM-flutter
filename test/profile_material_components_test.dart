import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSheetRoute;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_level_sheet.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_weekly_availability.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'owner language rows use native ListTile and semantic role/level at 200% RTL',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var manage = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.highContrastDark,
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
            body: ListView(
              children: [
                const ProfileLanguageTile(
                  code: 'ar',
                  ownerLayout: true,
                  paired: true,
                ),
                ProfileLanguageTile(
                  code: 'en',
                  level: 'ADVANCED',
                  ownerLayout: true,
                  paired: true,
                  onManage: () => manage++,
                ),
              ],
            ),
          ),
        ),
      );
      final tiles = find.byType(ListTile);
      expect(tiles, findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2));
      final colors = SadaTheme.highContrastDark.colorScheme;
      expect(tester.widgetList<Card>(find.byType(Card)).map((c) => c.color), [
        colors.primaryContainer,
        colors.tertiaryContainer,
      ]);
      expect(tester.getSize(tiles.last).height, greaterThanOrEqualTo(56));
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
      await tester.tap(tiles.last);
      expect(manage, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('native language level radio and weekly sheet on $platform', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(Brightness.light, platform: platform),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ListView(
                children: [
                  TextButton(
                    onPressed: () async {
                      result = await showLanguageLevelSheet(
                        context,
                        language: 'en',
                        current: 'BEGINNER',
                        levels: const ['BEGINNER', 'INTERMEDIATE', 'ADVANCED'],
                        removeValue: 'remove',
                      );
                    },
                    child: const Text('Open levels'),
                  ),
                  const ProfileWeeklyAvailability(
                    days: {
                      1: {'EVENING'},
                      3: {'MORNING'},
                    },
                    timezone: 'Africa/Casablanca',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open levels'));
      await tester.pumpAndSettle();
      final current = find.byKey(
        const ValueKey('profile-language-choice-BEGINNER'),
      );
      expect(tester.widget<RadioListTile<String>>(current).selected, isTrue);
      if (platform == TargetPlatform.iOS) {
        expect(
          ModalRoute.of(tester.element(current)),
          isA<CupertinoSheetRoute>(),
        );
        await tester.tap(find.text('Close'));
      } else {
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(result, isNull);
      await tester.tap(find.text('Open levels'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('profile-language-choice-ADVANCED')),
      );
      await tester.pumpAndSettle();
      expect(result, 'ADVANCED');
      final view = find.byKey(
        const ValueKey('profile-view-weekly-availability'),
      );
      await tester.ensureVisible(view);
      await tester.tap(view);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('weekly-availability-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('weekly-availability-3')),
        findsOneWidget,
      );
      if (platform == TargetPlatform.iOS) {
        expect(find.text('Close'), findsOneWidget);
        await tester.tap(find.text('Close'));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(view, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
