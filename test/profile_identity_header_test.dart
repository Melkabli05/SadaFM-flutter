import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('owner identity summarizes stored country and languages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final member = MemberProfile.fromJson({
      'id': 'me',
      'displayName': 'Salma',
      'username': 'salma',
      'countryCode': 'ma',
      'nativeLanguage': 'ar',
      'nativeLanguages': ['ar', 'fr'],
      'learningLanguages': [
        {'languageCode': 'en'},
        {'languageCode': 'es'},
      ],
    });

    Future<void> show(String? country, {bool enlargedArabic = false}) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(enlargedArabic ? 'ar' : 'en'),
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(enlargedArabic ? 2 : 1)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                MemberIdentityHeader(
                  name: member.name,
                  username: member.username,
                  avatarUrl: member.avatarUrl,
                  imageOrigin: null,
                  countryCode: country,
                  spokenLanguages: member.nativeLanguages,
                  learningLanguages: member.learning,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    expect(member.countryCode, 'MA');
    await show(member.countryCode);
    expect(find.textContaining('Morocco', findRichText: true), findsOneWidget);
    expect(find.text('Arabic'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('French'), findsNothing);

    tester.view.physicalSize = const Size(320, 680);
    await show(member.countryCode, enlargedArabic: true);
    expect(find.textContaining('المغرب', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
    await show(null);
    expect(find.textContaining('Morocco', findRichText: true), findsNothing);
  });
}
