import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActionSheet;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/conversation_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_greeting_welcome.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/demo_member_screen.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/public_profile_presentation.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Future<void> _openPeople(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userClientProvider.overrideWith(
          (_) => throw StateError('Demo called user API'),
        ),
        roomClientProvider.overrideWith(
          (_) => throw StateError('Demo called room API'),
        ),
      ],
      child: const SadaApp.preview(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('sada-nav-destination-1')));
  await tester.pumpAndSettle();
  expect(find.byType(AppBar), findsNothing);
  expect(
    find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.namesRoute == true &&
          widget.properties.label == 'People',
    ),
    findsOneWidget,
  );
}

void main() {
  testWidgets(
    'People filters cover the tabs and apply both tones as one draft',
    (tester) async {
      await _openPeople(tester);
      final trigger = find.byKey(const ValueKey('people-filter-trigger'));
      final tabs = find.byType(NavigationBar);
      final tabBottom = tester.getRect(tabs).bottom;
      final sheet = find.byType(MemberDirectoryFilterSheet);
      final spoken = find.byKey(const ValueKey('people-filter-group-spoken'));
      final learning = find.byKey(
        const ValueKey('people-filter-group-learning'),
      );
      final apply = find.text('Apply filters');
      final nativeFrench = find.byKey(
        const ValueKey('people-filter-spoken-fr'),
      );
      final learningEnglish = find.byKey(
        const ValueKey('people-filter-learning-en'),
      );

      Future<void> openSheet() async {
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
      }

      await openSheet();
      expect(tester.getRect(sheet).bottom, tabBottom);
      expect(find.text('Rooms').hitTestable(), findsNothing);
      expect(
        tester.widget<Card>(spoken).color,
        isNot(tester.widget<Card>(learning).color),
      );
      await tester.tap(nativeFrench);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(nativeFrench).selected, isTrue);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);

      await openSheet();
      expect(tester.widget<ChoiceChip>(nativeFrench).selected, isFalse);
      await tester.tap(nativeFrench);
      await tester.tap(learningEnglish);
      await tester.pumpAndSettle();
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(find.text('Chadia'), findsOneWidget);
      expect(find.text('Adam'), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'People filter controls stay reachable in short Arabic large text',
    (tester) async {
      await _openPeople(tester);
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SadaApp)),
      );
      container.read(localeProvider.notifier).select(const Locale('ar'));
      tester.view.physicalSize = const Size(320, 480);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('people-filter-trigger')));
      await tester.pumpAndSettle();

      final sheet = find.byType(MemberDirectoryFilterSheet);
      final context = tester.element(sheet);
      expect(Directionality.of(context), TextDirection.rtl);
      final apply = find.text(AppLocalizations.of(context)!.applyPeopleFilters);
      expect(apply.hitTestable(), findsOneWidget);
      final learningEnglish = find.byKey(
        const ValueKey('people-filter-learning-en'),
      );
      await tester.ensureVisible(learningEnglish);
      await tester.pumpAndSettle();
      await tester.tap(learningEnglish);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(learningEnglish).selected, isTrue);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('compact public profile opens Following actions as a sheet', (
    tester,
  ) async {
    await _openPeople(tester);
    await tester.tap(find.text('Chadia'));
    await tester.pumpAndSettle();
    final identity = find.byKey(const ValueKey('public-profile-identity'));
    final message = find.widgetWithText(FilledButton, 'Message');
    final following = find.byKey(const ValueKey('public-profile-following'));
    expect(identity, findsOneWidget);
    expect(tester.widget<Card>(identity).color, isNotNull);
    expect(
      tester.getSize(message).width,
      greaterThan(tester.getSize(following).width),
    );
    expect(
      tester.getRect(message).right,
      lessThan(tester.getRect(following).left),
    );
    await tester.tap(following);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Live alerts')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Unfollow')),
      findsOneWidget,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(following.hitTestable(), findsOneWidget);
    expect(find.byType(DemoMemberScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('iOS following uses native action sheet and cancellation', (
    tester,
  ) async {
    await _openPeople(tester);
    await tester.tap(find.text('Chadia'));
    await tester.pumpAndSettle();
    final following = find.byKey(const ValueKey('public-profile-following'));
    await tester.tap(following);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(find.text('Live alerts'), findsOneWidget);
    expect(find.text('Unfollow'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsNothing);
    expect(following.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('demo uses the full shared profile and keeps actions local', (
    tester,
  ) async {
    await _openPeople(tester);
    await tester.tap(find.text('Chadia'));
    await tester.pumpAndSettle();
    expect(find.byType(DemoMemberScreen), findsOneWidget);
    expect(find.byType(PublicProfileFrame), findsOneWidget);
    expect(find.byType(PublicProfileActions), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Join live room'), findsOneWidget);
    expect(find.text('Message'), findsOneWidget);
    expect(find.text('Languages'), findsOneWidget);
    expect(find.text('Block'), findsNothing);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(DemoMemberScreen)),
    );

    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Live alerts'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(scope.read(demoMutedLiveAlertsProvider), contains('chadia'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Demo profiles don’t have public links to share.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(scope.read(blocksProvider), isNot(contains('chadia')));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DemoMemberScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'demo Say hi keeps the draft on Back and saves explicitly without sending',
    (tester) async {
      await _openPeople(tester);
      final search = find.byKey(const ValueKey('people-search'));
      await tester.enterText(search, 'Omar');
      await tester.pumpAndSettle();
      final omarRow = find.descendant(
        of: find.byKey(const ValueKey('omar')),
        matching: find.text('Omar'),
      );
      await tester.ensureVisible(omarRow);
      await tester.tap(omarRow);
      await tester.pumpAndSettle();
      expect(find.byType(DemoMemberScreen), findsOneWidget);
      final sayHi = find.widgetWithText(FilledButton, 'Say hi');
      await tester.tap(sayHi);
      await tester.pumpAndSettle();
      expect(find.byType(DmGreetingWelcome), findsOneWidget);
      expect(find.text('Say hi to Omar'), findsOneWidget);
      final starter = find.byKey(const ValueKey('dm-starter-0'));
      final composer = find.byKey(const ValueKey('dm-composer'));
      final scope = ProviderScope.containerOf(tester.element(composer));
      expect(tester.testTextInput.isVisible, isFalse);
      expect(scope.read(chatProvider).messages['omar'], isNull);
      await tester.ensureVisible(starter);
      await tester.tap(starter);
      await tester.pumpAndSettle();
      final selected = tester.widget<TextField>(composer).controller!.text;
      expect(selected, contains('English'));
      expect(tester.testTextInput.isVisible, isTrue);
      expect(scope.read(chatProvider).messages['omar'], isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(sayHi);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(composer).controller!.text, selected);
      final send = find.byTooltip('Send demo request');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('dm-request-dock')),
          matching: composer,
        ),
        findsOneWidget,
      );
      expect(tester.getSize(composer).width, greaterThan(270));
      expect(tester.getSize(send).width, greaterThanOrEqualTo(48));
      await tester.tap(send);
      await tester.pumpAndSettle();
      final confirmation = find.text('Saved in demo. Nothing was sent.');
      final status = find.byType(DmOutgoingRequestStatus);
      final check = find.descendant(
        of: status,
        matching: find.byIcon(Icons.check_circle_outline),
      );
      expect(confirmation, findsOneWidget);
      final group = tester
          .getRect(check)
          .expandToInclude(tester.getRect(confirmation));
      expect(group.center.dx, closeTo(tester.getCenter(status).dx, 0.5));
      expect(tester.widget<Text>(confirmation).textAlign, TextAlign.center);
      expect(scope.read(chatProvider).messages['omar']!.single.text, selected);
      expect(find.byType(ConversationScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Message'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.widget<SearchBar>(search).controller!.text, 'Omar');
      expect(tester.takeException(), isNull);
    },
  );
}
