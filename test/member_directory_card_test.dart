import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_item.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('shows the match reason before opt-in numeric details', (
    tester,
  ) async {
    final member = MemberSummary.fromJson({
      'id': 'partner',
      'displayName': 'Alex',
      'username': 'alex',
      'nativeLanguage': 'en',
      'learningLanguages': [
        {'languageCode': 'ar'},
      ],
      'followedByMe': false,
      'matchExplanation': {
        'score': 55,
        'reasons': [
          {
            'code': 'NATIVE_TARGET_MATCH',
            'values': ['en'],
          },
          {'code': 'SIMILAR_LEVEL', 'values': []},
        ],
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MemberDirectoryItem(
            member: member,
            imageOrigin: Uri.https('sadafm.example'),
            isMatchCard: true,
            showLiveNotifications: false,
            isBusy: false,
            onOpenProfile: () {},
            onToggleFollow: () {},
            onOpenLiveNotifications: () {},
            onBlock: () {},
            onJoinRoom: () {},
          ),
        ),
      ),
    );

    expect(find.text('Alex'), findsOneWidget);
    expect(find.textContaining('similar level'), findsOneWidget);
    expect(find.text('55% fit'), findsNothing);

    await tester.tap(find.text('Match details'));
    await tester.pumpAndSettle();
    expect(find.text('55% fit'), findsOneWidget);
  });
}
