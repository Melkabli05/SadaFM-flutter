import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/notifications_provider.dart';

void main() {
  test('room starts muted and stays connected until leave', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(roomSessionProvider.notifier);
    ctrl.join(demoRooms.first);
    expect(c.read(roomSessionProvider).muted, isTrue);
    ctrl.toggleMic();
    expect(c.read(roomSessionProvider).muted, isFalse);
    ctrl.leave();
    expect(c.read(roomSessionProvider).room, isNull);
  });
  test('pending request blocks sends until accepted', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(chatProvider.notifier);
    final before = List.of(c.read(chatProvider).messages['adam']!);
    expect(before, isNotEmpty);
    expect(ctrl.send('adam', 'Hello'), isFalse);
    expect(c.read(chatProvider).messages['adam'], before);
    expect(c.read(chatProvider).requests, contains('adam'));
    ctrl.accept('adam');
    expect(c.read(chatProvider).requests, isNot(contains('adam')));
    expect(ctrl.send('adam', 'Hello'), isTrue);
    final after = c.read(chatProvider).messages['adam']!;
    expect(after.length, before.length + 1);
    expect(after.take(before.length), before);
    expect(after.last.text, 'Hello');
    expect(after.last.mine, isTrue);
  });
  test('opening a chat clears demo unread state', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(chatProvider.notifier).open('chadia');
    expect(c.read(chatProvider).unread.contains('chadia'), isFalse);
  });
  test('room comments enforce supplied text limit', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(roomSessionProvider.notifier);
    ctrl.join(demoRooms.first);
    ctrl.comment(List.filled(501, 'a').join());
    expect(c.read(roomSessionProvider).comments, isEmpty);
    ctrl.comment(List.filled(500, 'a').join());
    expect(c.read(roomSessionProvider).comments.length, 1);
  });
  test('declined requests cannot be reopened as direct messages', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(chatProvider.notifier);
    ctrl.decline('adam');
    ctrl.accept('adam');
    expect(ctrl.send('adam', 'Hi'), isFalse);
    expect(c.read(chatProvider).messages.containsKey('adam'), isFalse);
  });
  test('blocking removes follow and prevents sends', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(blocksProvider.notifier).block('chadia');
    expect(c.read(followsProvider).contains('chadia'), isFalse);
    expect(c.read(chatProvider.notifier).send('chadia', 'Hi'), isFalse);
  });
  test('only the demo host can launch an activity', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(roomSessionProvider.notifier);
    ctrl.join(demoRooms.first);
    ctrl.preview(DemoActivity.storyChain);
    expect(c.read(roomSessionProvider).activity, isNull);

    ctrl.join(const DemoRoom('owned', 'Owned', 'en', 'Jilali', 1, owned: true));
    ctrl.preview(DemoActivity.storyChain);
    expect(c.read(roomSessionProvider).activity, DemoActivity.storyChain);
    ctrl.leave();
    expect(c.read(roomSessionProvider).activity, isNull);
  });
  test('listeners cannot unmute', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(roomSessionProvider.notifier);
    ctrl.join(demoRooms.first);
    ctrl.leaveStage();
    ctrl.toggleMic();
    expect(c.read(roomSessionProvider).muted, isTrue);
    ctrl.raiseHand();
    expect(c.read(roomSessionProvider).handRaised, isTrue);
    ctrl.leave();
    expect(c.read(roomSessionProvider).activity, isNull);
  });
  test('mark read preserves history, removal and undo restore state', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(visibleAlertsProvider.notifier);
    c.read(alertsProvider.notifier).read(0);
    expect(c.read(visibleAlertsProvider).contains(0), isTrue);
    ctrl.remove(1);
    expect(c.read(alertsProvider), isEmpty);
    ctrl.restore(1, true);
    expect(c.read(alertsProvider), {1});
    ctrl.clear();
    expect(c.read(visibleAlertsProvider), isEmpty);
  });
  test('room draft survives same-room navigation and clears after send', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(roomSessionProvider.notifier);
    ctrl.join(demoRooms.first);
    ctrl.saveDraft('unfinished');
    ctrl.join(demoRooms.first);
    expect(c.read(roomSessionProvider).draft, 'unfinished');
    expect(ctrl.comment('unfinished'), isTrue);
    expect(c.read(roomSessionProvider).draft, isEmpty);
    ctrl.saveDraft('other draft');
    ctrl.join(demoRooms.last);
    expect(c.read(roomSessionProvider).draft, isEmpty);
  });
  test('chat drafts are isolated by conversation', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(chatDraftProvider.notifier);
    ctrl.save('chadia', 'First');
    ctrl.save('negan', 'Second');
    ctrl.save('chadia', '');
    expect(c.read(chatDraftProvider)['negan']?.text, 'Second');
    expect(c.read(chatDraftProvider)['chadia'], isNull);
  });
}
