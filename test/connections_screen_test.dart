import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/screens/connections_screen.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/demo_member_screen.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'preview Connections opens profiles and keeps follow actions separate',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final container = ProviderContainer(
        overrides: [
          userClientProvider.overrideWith(
            (_) => throw StateError('Preview must not call user service'),
          ),
          roomClientProvider.overrideWith(
            (_) => throw StateError('Preview must not call room service'),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SadaApp.preview(),
        ),
      );
      final router = container.read(routerProvider);
      await tester.pumpAndSettle();
      router.go('/connections?tab=following');
      await tester.pumpAndSettle();
      final followers = find.byKey(const ValueKey('connection-mode-0'));
      final following = find.byKey(const ValueKey('connection-mode-1'));
      final pill = find.byKey(const ValueKey('connection-mode-indicator'));
      expect(
        tester.widget<AnimatedAlign>(pill).alignment,
        AlignmentDirectional.centerEnd,
      );
      expect(find.text('Chadia'), findsOneWidget);
      expect(find.text('Negan'), findsNothing);

      await tester.drag(find.byType(TabBarView), const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(
        tester.widget<AnimatedAlign>(pill).alignment,
        AlignmentDirectional.centerStart,
      );
      expect(find.text('Negan'), findsOneWidget);
      final avatar = tester.widgetList<PersonAvatar>(find.byType(PersonAvatar));
      expect(
        avatar.any(
          (widget) => widget.imageUrl == 'asset:assets/avatars/negan.jpg',
        ),
        isTrue,
      );
      await tester.tap(find.text('Negan'));
      await tester.pumpAndSettle();
      expect(find.byType(DemoMemberScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Follow back'));
      await tester.pumpAndSettle();
      await tester.tap(following);
      await tester.pumpAndSettle();
      expect(find.text('Negan'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('demo-following-negan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unfollow'));
      await tester.pumpAndSettle();
      expect(find.text('Negan'), findsNothing);
      await tester.tap(followers);
      await tester.pumpAndSettle();
      expect(find.text('Negan'), findsOneWidget);
      expect(find.text('Follow back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('preview Connections fits large Arabic text and reduced motion', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.highContrastDark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const ConnectionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final screen = tester.element(find.byType(ConnectionsScreen));
    final tabs = DefaultTabController.of(
      tester.element(find.byType(TabBarView)),
    );
    expect(Directionality.of(screen), TextDirection.rtl);
    expect(tabs.animationDuration, Duration.zero);
    await tester.tap(find.byKey(const ValueKey('connection-mode-1')));
    await tester.pumpAndSettle();
    expect(tabs.index, 1);
    expect(tester.takeException(), isNull);
  });
}
