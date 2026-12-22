import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_item.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'shows one match reason and keeps numeric details out of the directory',
    (tester) async {
      var opens = 0;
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
            {
              'code': 'SHARED_INTERESTS',
              'values': ['RUNNING'],
            },
          ],
        },
      });
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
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
                onOpenProfile: () => opens++,
                onToggleFollow: () {},
                onOpenLiveNotifications: () {},
                onBlock: () {},
                onJoinRoom: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Alex'), findsOneWidget);
      expect(find.byType(ListTile), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
      final tile = tester.getRect(find.byType(ListTile));
      final avatar = tester.getRect(find.byType(CircleAvatar));
      expect(avatar.top, greaterThanOrEqualTo(tile.top));
      expect(avatar.bottom, lessThanOrEqualTo(tile.bottom));

      expect(find.text('You both like running'), findsOneWidget);
      expect(find.textContaining('similar level'), findsNothing);
      expect(find.text('55% fit'), findsNothing);

      expect(find.text('Match details'), findsNothing);
      expect(find.byType(SadaContextMenu), findsNothing);
      await tester.tap(find.text('Alex'));
      expect(opens, 1);
    },
  );
}
