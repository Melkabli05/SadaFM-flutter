import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_item.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('People keeps language context before the primary action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var opens = 0;
    var follows = 0;
    var changesAlerts = 0;

    Future<void> show({required bool followed, bool enlarged = false}) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: Locale(enlarged ? 'ar' : 'en'),
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(enlarged ? 2 : 1)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  MemberDirectoryItem(
                    member: MemberSummary.fromJson({
                      'id': 'hana',
                      'displayName': 'Hana',
                      'username': 'hana',
                      'nativeLanguage': 'fr',
                      'learningLanguages': [
                        {'languageCode': 'ar'},
                      ],
                      'followedByMe': followed,
                    }),
                    imageOrigin: Uri.https('test.invalid'),
                    isMatchCard: true,
                    showLiveNotifications: followed,
                    isBusy: false,
                    onOpenProfile: () => opens++,
                    onToggleFollow: () => follows++,
                    onOpenLiveNotifications: () => changesAlerts++,
                    onBlock: () {},
                    onJoinRoom: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(followed: false);
    final follow = find.widgetWithText(TextButton, 'Follow');
    final title = find.text('Hana');
    final labels = find.textContaining('French', findRichText: true);
    expect(tester.getTopLeft(title).dy, lessThan(tester.getTopLeft(labels).dy));
    expect(
      tester.getTopLeft(labels).dy,
      lessThan(tester.getTopLeft(follow).dy),
    );
    await tester.tap(title);
    await tester.tap(follow);
    expect((opens, follows), (1, 1));
    expect(find.text('Message'), findsNothing);

    await show(followed: true);
    expect(follow, findsNothing);
    expect(find.text('Message'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    final menu = find.byType(PopupMenuItem<String>);
    expect(menu, findsNWidgets(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Live alerts'));
    expect(changesAlerts, 1);

    await show(followed: true, enlarged: true);
    expect(tester.takeException(), isNull);
  });
}
