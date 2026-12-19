import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_languages.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/account_profile_view.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'profile prioritizes language rows and compact connection actions',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var followers = 0, following = 0;
      final member = const MemberProfile(
        'me',
        'Salma',
        'salma',
        'ar',
        ['en', 'fr'],
        'A longer biography that must come after the languages.',
        null,
        socialStats: MemberSocialStats(followerCount: 12, followingCount: 24),
      );
      Widget app(Locale locale, double scale) => ProviderScope(
        overrides: [
          profileLanguagesProvider('me').overrideWith(
            (ref) async => const LanguageMatrix(
              nativeLanguages: ['ar'],
              learningLanguages: [
                LearningLanguageEntry('en', 'ADVANCED'),
                LearningLanguageEntry('fr', 'BEGINNER'),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          theme: SadaTheme.light,
          darkTheme: SadaTheme.dark,
          themeMode: locale.languageCode == 'ar'
              ? ThemeMode.dark
              : ThemeMode.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: AccountProfileView(
              member: member,
              imageOrigin: Uri.https('test.invalid'),
              roomId: null,
              onUploadAvatar: (_, _) async {},
              onEditProfile: () {},
              onOpenFollowers: () => followers++,
              onOpenFollowing: () => following++,
              onOpenAchievements: () {},
              onSignOut: () {},
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(const Locale('en'), 1));
      await tester.pumpAndSettle();
      final left = find.byKey(const ValueKey('profile-followers'));
      final right = find.byKey(const ValueKey('profile-following'));
      expect(tester.getTopLeft(left).dy, tester.getTopLeft(right).dy);
      await tester.tap(left);
      await tester.tap(right);
      expect((followers, following), (1, 1));
      expect(find.byType(ProfileLanguageTile), findsNWidgets(3));
      final lastLanguage = find.byType(ProfileLanguageTile).last;
      final bio = find.text(member.bio);
      await tester.ensureVisible(bio);
      expect(
        tester.getTopLeft(lastLanguage).dy,
        lessThan(tester.getTopLeft(bio).dy),
      );
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(320, 680);
      await tester.pumpWidget(app(const Locale('ar'), 2));
      await tester.pumpAndSettle();
      final list = find.byType(ListView).first;
      await tester.drag(list, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.ensureVisible(right);
      expect(tester.getTopLeft(left).dy, lessThan(tester.getTopLeft(right).dy));
      expect(tester.takeException(), isNull);
    },
  );
}
