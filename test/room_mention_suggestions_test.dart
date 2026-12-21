import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_bar.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _roster = [
  RoomSpeaker('me', 'Me', null, username: 'myself'),
  RoomSpeaker('nora-1', 'Nora', null, username: 'nora.m'),
  RoomSpeaker('nora-2', 'Nora', null, username: 'nora.r'),
  RoomSpeaker('ali', 'Ali', null, username: 'ali'),
  RoomSpeaker('noris', 'Noris', null, username: 'learn_en'),
];

void main() {
  test('rank prefers reply and recent authors, but text match wins', () {
    Iterable<String> ids(String query) => rankRoomMentions(
      roster: [..._roster, _roster[1]],
      myId: 'me',
      query: query,
      replyAuthorId: 'ali',
      recentAuthors: ['nora-2', 'out-of-room', 'nora-2', 'noris'],
    ).map((person) => person.id);
    expect(ids(''), ['ali', 'nora-2', 'noris', 'nora-1']);
    expect(ids('NoR'), ['nora-2', 'noris', 'nora-1']);
    expect(ids('NORA.M'), ['nora-1']);
    expect(ids('Nora'), ['nora-2', 'nora-1']);
    expect(ids('out'), isEmpty);
  });

  testWidgets('duplicate names show handles and an old query is ignored', (
    tester,
  ) async {
    final controller = RoomMentionController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    final searches = <String, Completer<RoomAudiencePage>>{};
    Future<RoomAudiencePage> search(String query, String? cursor) =>
        (searches[query] = Completer()).future;
    RoomAudiencePage response(String id, String name) =>
        RoomAudiencePage.fromJson({
          'searchApplied': true,
          'audiencePreview': [
            {'userId': id, 'displayName': name},
          ],
          'hasMoreAudience': false,
        });

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              RoomMentionBar(
                controller: controller,
                focusNode: focus,
                participants: _roster,
                myId: 'me',
                replyAuthorId: 'nora-2',
                onSearch: search,
              ),
              TextField(controller: controller, focusNode: focus),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '@');
    await tester.pumpAndSettle();
    expect(find.text('@nora.m'), findsOneWidget);
    expect(find.text('@nora.r'), findsOneWidget);
    final reply = find.byKey(const ValueKey('room-mention-choice-nora-2'));
    final other = find.byKey(const ValueKey('room-mention-choice-nora-1'));
    expect(tester.getTopLeft(reply).dx, lessThan(tester.getTopLeft(other).dx));
    expect(searches, isEmpty);

    await tester.enterText(find.byType(TextField), '@far');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), '@son');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(searches.keys, ['far', 'son']);
    searches['son']!.complete(response('son-id', 'Sonya'));
    await tester.pumpAndSettle();
    expect(find.text('Sonya'), findsOneWidget);
    searches['far']!.complete(response('bad-id', 'Sonia'));
    await tester.pumpAndSettle();
    expect(find.text('Sonia'), findsNothing);

    expect(controller.mentions, isEmpty);
    await tester.tap(find.text('Sonya'));
    await tester.pumpAndSettle();
    expect(controller.text, '@Sonya ');
    expect(controller.mentions.single.userId, 'son-id');
    expect(focus.hasFocus, isTrue);
  });
}
