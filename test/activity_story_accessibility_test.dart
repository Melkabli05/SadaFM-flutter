import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_story_completion.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'story consent reflows in Arabic at 200 percent high contrast',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final story = ActivityStory({
        'status': 'COMPLETED',
        'authorId': 'me',
        'prompt': 'بدأت الحكاية',
        'storyLines': [
          {'userId': 'me', 'author': 'محمد', 'text': 'ثم ظهر طائر صغير'},
        ],
        'storyConsents': {},
      });
      StoryConsent? chosen;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: SadaTheme.highContrastDark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              highContrast: true,
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: StoryShareCard(
                story: story,
                me: 'me',
                enabled: true,
                onConsent: (value) => chosen = value,
                onCopy: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final option = find.byKey(const ValueKey('story-consent-anonymous'));
      await tester.ensureVisible(option);
      expect(tester.getSize(option).height, greaterThanOrEqualTo(48));
      await tester.tap(option);
      expect(chosen, StoryConsent.anonymous);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
