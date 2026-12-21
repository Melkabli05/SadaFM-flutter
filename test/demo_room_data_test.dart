import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/demo_room_comment_tile.dart';
import 'package:sadafm_mobile/design_system/language_correction_card.dart';

void main() {
  test(
    'demo participants and comment threads remain internally consistent',
    () {
      for (final room in demoRooms) {
        final people = [...room.speakers, ...room.listeners];
        expect(people, hasLength(room.count), reason: room.id);
        expect(people.toSet(), hasLength(room.count), reason: room.id);
        expect(room.maxStageSeats, isIn([8, 10, 12]));
        if (room.count == 1) {
          expect(room.listeners, isEmpty);
          expect(room.seedComments, isEmpty);
          continue;
        }
        expect(room.seedComments.length, greaterThanOrEqualTo(4));
        final sourceTexts = <String, String>{};
        for (final item in room.seedComments) {
          if (item.replyTo case final target?) {
            expect(sourceTexts, contains(target), reason: room.id);
            if (item.corrected != null) expect(item.text, sourceTexts[target]);
          }
          if (item.id case final id?) {
            expect(sourceTexts, isNot(contains(id)), reason: room.id);
            sourceTexts[id] = item.text;
          }
          expect(item.reactions.values.every((count) => count > 0), isTrue);
        }
      }
      for (final language in ['en', 'fr', 'ar', 'es']) {
        final samples = demoRooms
            .where((room) => room.language == language)
            .expand((room) => room.seedComments);
        expect(samples.any((item) => item.corrected != null), isTrue);
        expect(samples.any((item) => item.reactions.isNotEmpty), isTrue);
      }
    },
  );

  testWidgets('offline room shows reactions, reply previews and corrections', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    final join = find.text('Join room').first;
    await tester.ensureVisible(join);
    await tester.tap(join);
    await tester.pumpAndSettle();

    expect(find.text('English practice'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('room-listener-count')),
        matching: find.text('15'),
      ),
      findsOneWidget,
    );
    expect(find.text('Listening · 15'), findsNothing);
    expect(find.byType(SadaReactionChip), findsWidgets);
    expect(find.byType(DemoRoomCommentTile), findsWidgets);
    final reply = find.textContaining('What do you say to break the ice').last;
    await tester.ensureVisible(reply);
    await tester.tap(reply);
    await tester.pumpAndSettle();
    expect(find.text('Original message'), findsWidgets);
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();
    final correction = find.byType(LanguageCorrectionCard);
    await tester.ensureVisible(correction);
    expect(
      find.descendant(
        of: correction,
        matching: find.text('I agree with you.', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
