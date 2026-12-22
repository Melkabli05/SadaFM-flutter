import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/alerts_inbox.dart';

void main() {
  for (final (size, pinned) in [
    (const Size(320, 400), false),
    (const Size(390, 844), true),
  ]) {
    testWidgets('alert categories are pinned only with enough space: $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          home: Scaffold(
            body: AlertsInbox<String>(
              options: const {
                'all': 'All',
                'unread': 'Unread',
                'live': 'Live rooms',
                'social': 'Social',
              },
              value: 'all',
              onChanged: (value) => selected = value,
              children: [
                for (var i = 0; i < 30; i++) ListTile(title: Text('Alert $i')),
              ],
            ),
          ),
        ),
      );
      final live = find.widgetWithText(ChoiceChip, 'Live rooms');
      await tester.tap(live);
      expect(selected, 'live');
      final start = tester.getTopLeft(live).dy;
      await tester.drag(find.byType(ListView), const Offset(0, -150));
      await tester.pumpAndSettle();
      if (pinned) {
        expect(tester.getTopLeft(live).dy, start);
      } else {
        expect(live.hitTestable(), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
