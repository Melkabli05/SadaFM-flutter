import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/achievements/models/engagement_progress.dart';
import 'package:sadafm_mobile/features/achievements/presentation/providers/earned_badges.dart';
import 'package:sadafm_mobile/features/achievements/presentation/widgets/profile_achievements_section.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'profile shows at most three earned server badges and opens gallery',
    (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var opened = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            earnedProgressProvider.overrideWith(
              (ref) async => EngagementProgress(
                totalPoints: 42,
                wordSolvesCount: 0,
                quizCorrectCount: 1,
                activitiesParticipatedCount: 1,
                activeDaysCount: 1,
                summary: const EngagementProgressSummary(
                  unlockedCount: 4,
                  totalCount: 5,
                ),
                badges: [
                  for (var index = 0; index < 5; index++)
                    AchievementBadge(
                      id: '$index',
                      title: 'Badge $index',
                      description: 'Recorded by the service',
                      category: 'consistency',
                      icon: 'bolt',
                      unlocked: index > 0,
                      current: index > 0 ? 1 : 0,
                      target: 1,
                      progressPercent: index > 0 ? 100 : 0,
                      progressLabel: index > 0 ? '1 of 1' : '0 of 1',
                      categoryLabel: 'Room',
                    ),
                ],
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: SadaTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: ProfileAchievementsSection(onOpenGallery: () => opened++),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final index in [1, 2, 3]) {
        expect(
          find.byKey(ValueKey('profile-achievement-$index')),
          findsOneWidget,
        );
      }
      expect(find.text('Badge 0'), findsNothing);
      expect(find.text('Badge 4'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('profile-view-achievements')));
      expect(opened, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
