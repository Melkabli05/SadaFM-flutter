import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/demo_activity_workspace.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  testWidgets(
    'all games reflow at large Arabic text and high contrast',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(
            highContrast: true,
            disableAnimations: true,
          );
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final container = await openPreviewRoom(
        tester,
        'host-topic',
        size: const Size(320, 640),
      );
      container.read(localeProvider.notifier).select(const Locale('ar'));
      container.read(themeProvider.notifier).select(ThemeMode.dark);
      await tester.pumpAndSettle();
      final controller = container.read(roomSessionProvider.notifier);
      for (final game in DemoActivity.values) {
        controller.preview(game);
        await tester.pumpAndSettle();
        final peek = find.byKey(const ValueKey('demo-room-activity-peek'));
        await tester.ensureVisible(peek);
        final expand = find.byKey(const ValueKey('room-expand-activity'));
        await tester.tap(expand.evaluate().isNotEmpty ? expand : peek);
        await tester.pumpAndSettle();
        final sheet = find.byType(DemoActivityWorkspace);
        expect(Directionality.of(tester.element(sheet)), TextDirection.rtl);
        final prompt = find.descendant(
          of: sheet,
          matching: find.byType(ActivityPromptCard),
        );
        expect(prompt, findsOneWidget);
        await tester.ensureVisible(prompt);
        expect(tester.takeException(), isNull, reason: game.name);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        controller.endPreview(game);
        await tester.pumpAndSettle();
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
