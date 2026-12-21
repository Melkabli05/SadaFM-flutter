import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/keyboard_visibility.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_inbox_controls.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'compose FAB clears shell insets, mirrors in RTL and hides for the keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<void> display({required bool keyboard}) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: SadaTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(bottom: 92),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: SadaKeyboardVisibility(
              visible: keyboard,
              child: ChatInboxScaffold(
                body: const SizedBox.expand(),
                onCompose: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final fab = find.byKey(const ValueKey('chat-compose-action'));
      await display(keyboard: false);
      expect(tester.getCenter(fab).dx, lessThan(160));
      expect(tester.getBottomLeft(fab).dy, lessThan(680 - 92));
      expect(tester.getSize(fab), const Size.square(56));
      final shape =
          tester.widget<FloatingActionButton>(fab).shape!
              as WidgetStateOutlinedBorder;
      expect(
        shape.resolve({WidgetState.pressed}),
        SadaShapes.expressiveSurface,
      );
      await display(keyboard: true);
      expect(fab, findsNothing);
    },
  );
}
