import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';

import 'demo_room_scenarios_test.dart' show openPreviewRoom;

void main() {
  test('topic does not duplicate the room title or a placeholder', () {
    expect(
      distinctRoomTopic('  English practice ', title: 'english practice'),
      isNull,
    );
    expect(
      distinctRoomTopic('Travel tips', title: 'English practice'),
      'Travel tips',
    );
  });

  testWidgets(
    'short keyboard header keeps the demo title and moves host actions to the dock',
    (tester) async {
      final container = await openPreviewRoom(
        tester,
        'quiet-solo',
        size: const Size(320, 460),
      );
      final field = find.byKey(
        const ValueKey('preview-room-comment-quiet-solo'),
      );
      await tester.enterText(field, 'My room draft');
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      expect(find.text('Solo warm-up'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.textContaining('Demo preview'),
        ),
        findsNothing,
      );
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.toolbarHeight, lessThan(48));
      expect(find.byKey(const ValueKey('preview-host-menu')), findsNothing);
      expect(find.byTooltip('Minimize room'), findsNothing);
      expect(find.byIcon(Icons.sensors), findsNothing);
      expect(tester.getRect(field).bottom, lessThanOrEqualTo(210));
      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      expect(find.text('Minimize room'), findsOneWidget);
      expect(find.text('Room settings'), findsOneWidget);
      expect(find.text('Leave room'), findsOneWidget);
      expect(find.text('End room for everyone'), findsOneWidget);
      expect(container.read(roomSessionProvider).draft, 'My room draft');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('normal preview header keeps Minimize distinct from Leave', (
    tester,
  ) async {
    await openPreviewRoom(tester, 'full-stage', size: const Size(320, 568));
    final header = find.byType(AppBar);
    Finder icon(IconData icon) =>
        find.descendant(of: header, matching: find.byIcon(icon));
    expect(icon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    expect(icon(Icons.more_vert), findsOneWidget);
    expect(icon(Icons.logout_rounded), findsNothing);
    expect(icon(Icons.sensors), findsNothing);
    expect(icon(Icons.people_outline), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('28 participants'), findsOneWidget);
    semantics.dispose();

    expect(find.byType(RoomHeaderMenu), findsOneWidget);
    expect(find.byTooltip('Minimize room'), findsOneWidget);
    await tester.tap(find.byTooltip('Room actions'));
    await tester.pumpAndSettle();
    expect(find.text('Leave room'), findsOneWidget);
    expect(find.text('End room for everyone'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
