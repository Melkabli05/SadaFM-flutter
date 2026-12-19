import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/alert_presentation.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/live_alerts_view.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

InboxItem _item(
  String id, {
  String type = 'HOST_WENT_LIVE',
  String target = 'room',
  bool read = false,
}) => InboxItem.fromJson({
  'id': id,
  'type': type,
  'actorName': 'Sara',
  'actorId': 'actor',
  'referenceId': target,
  'createdAt': DateTime.now().toIso8601String(),
  'title': 'English practice',
  'body': 'Morning café',
  'read': read,
});

void main() {
  test('historical events cannot look joinable without fresh availability', () {
    final room = _item('room-notification');
    final invite = _item('invite', type: 'ROOM_DIRECT_INVITE');
    final reply = _item('reply', type: 'COMMENT_REPLY');
    for (final item in [room, invite, reply]) {
      expect(
        alertAction(item, room: AlertRoomStatus.unknown),
        AlertAction.none,
      );
      expect(alertAction(item, room: AlertRoomStatus.ended), AlertAction.none);
      expect(
        alertAction(item, room: AlertRoomStatus.unavailable, current: true),
        AlertAction.none,
      );
    }
    expect(alertAction(room, room: AlertRoomStatus.live), AlertAction.join);
    expect(
      alertAction(room, room: AlertRoomStatus.live, joining: true),
      AlertAction.joining,
    );
    expect(
      alertAction(room, room: AlertRoomStatus.unknown, current: true),
      AlertAction.returnToRoom,
    );
    expect(
      alertAction(reply, room: AlertRoomStatus.live),
      AlertAction.discussion,
    );
  });

  test('digests keep individual read state and invitations independent', () {
    final items = [
      _item('a'),
      _item('b', read: true),
      _item('c', type: 'ROOM_DIRECT_INVITE'),
    ];
    final groups = groupAlerts(items);
    expect(groups.map((group) => group.length), [2, 1]);
    expect(groups.first.map((item) => item.read), [false, true]);
  });

  test('SSE decodes independently of notification IDs and drops malformed relationship data', () {
    expect(
      inboxSignalFor(
        const ServerEvent(
          'relationship',
          '{"userId":"actor","following":false,"followsMe":true}',
          null,
        ),
      ),
      (
        actorId: 'actor',
        following: false,
        followsMe: true,
        refresh: false,
        dmEvent: null,
      ),
    );
    expect(
      inboxSignalFor(const ServerEvent('relationship', '{', null)),
      isNull,
    );
    expect(inboxSignalFor(const ServerEvent('ping', '', null)), isNull);
  });

  test('bulk read is bounded to the loaded notification anchor', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.pathSegments, [
        'api',
        'v1',
        'notifications',
        'mark-read-through',
        'snapshot-id',
      ]);
      expect(request.headers['authorization'], 'Bearer test');
      return http.Response('', 204);
    });
    addTearDown(client.close);
    final api = NotificationsApi(
      ApiClient(
        origin: Uri.parse('https://example.test'),
        client: client,
        accessToken: () async => 'test',
      ),
    );
    await api.readThrough('snapshot-id');
  });

  testWidgets(
    'room actions change in place and follower actions require confirmed state',
    (tester) async {
      var roomStatus = AlertRoomStatus.unknown;
      var followCount = 0;
      late StateSetter rebuild;
      final follower = _item('follower', type: 'NEW_FOLLOWER');
      final host = _item('a');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            memberRelationshipProvider(
              'actor',
            ).overrideWith((ref) async => (following: false, followsMe: true)),
          ],
          child: MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return _view(
                  [host, follower],
                  status: roomStatus,
                  onFollowBack: (_) => followCount++,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Join room'), findsNothing);
      expect(find.text('Follow back'), findsOneWidget);
      final oceanMarks = find.byWidgetPredicate(
        (widget) =>
            widget is SadaAccentIcon &&
            widget.accent == SadaAccent.ocean &&
            widget.icon == Icons.graphic_eq,
      );
      final coralMarks = find.byWidgetPredicate(
        (widget) =>
            widget is SadaAccentIcon &&
            widget.accent == SadaAccent.coral &&
            widget.icon == Icons.person_add_alt_outlined,
      );
      expect(oceanMarks, findsOneWidget);
      expect(coralMarks, findsOneWidget);
      await tester.tap(find.text('Follow back'));
      expect(followCount, 1);

      rebuild(() => roomStatus = AlertRoomStatus.live);
      await tester.pumpAndSettle();
      expect(find.text('Join room'), findsOneWidget);
      expect(oceanMarks, findsOneWidget);
      expect(coralMarks, findsOneWidget);
      rebuild(() => roomStatus = AlertRoomStatus.ended);
      await tester.pumpAndSettle();
      expect(find.text('Join room'), findsNothing);
      expect(find.textContaining('Room ended'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unknown follow state and segmented groups fit 320dp Arabic RTL at large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 720);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            memberRelationshipProvider('actor').overrideWith((ref) async {
              throw StateError('offline');
            }),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: SadaTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: _view([
              _item('a'),
              _item('b'),
              _item('social', type: 'NEW_FOLLOWER'),
            ]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ExpansionTile), findsOneWidget);
      expect(find.text('متابعة بالمقابل'), findsNothing);
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('alert swipe is reveal-only and shows only one RTL shortcut', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    String? open;
    final removals = <String>[];
    final items = [
      _item('one', type: 'ROOM_DIRECT_INVITE'),
      _item('two', type: 'ROOM_DIRECT_INVITE'),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          memberRelationshipProvider('actor').overrideWith((ref) async {
            throw StateError('offline');
          }),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, update) => _view(
              items,
              revealedAlertId: open,
              onSwipeChanged: (id, revealed) => update(() {
                if (revealed) {
                  open = id;
                } else if (open == id) {
                  open = null;
                }
              }),
              onRemove: (item) => removals.add(item.id),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final action = find.byTooltip('إزالة التنبيه');
    final first = find.byKey(const ValueKey('alert-swipe-one'));
    final second = find.byKey(const ValueKey('alert-swipe-two'));
    expect(action, findsNothing);

    await tester.drag(first, const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(action, findsNothing);

    await tester.drag(first, const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(action, findsOneWidget);
    expect(open, 'one');
    expect(removals, isEmpty);

    await tester.drag(second, const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(action, findsOneWidget);
    expect(open, 'two');
    expect(removals, isEmpty);

    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(removals, ['two']);
    expect(open, isNull);
    expect(action, findsNothing);
    expect(tester.takeException(), isNull);
  });
}

LiveAlertsView _view(
  List<InboxItem> items, {
  AlertRoomStatus status = AlertRoomStatus.unknown,
  ValueChanged<InboxItem>? onFollowBack,
  String? revealedAlertId,
  void Function(String, bool)? onSwipeChanged,
  ValueChanged<InboxItem>? onRemove,
}) => LiveAlertsView(
  items: items,
  imageOrigin: Uri.parse('https://example.test'),
  filter: NotificationFilter.all,
  unreadCount: items.length,
  busy: false,
  isLoading: false,
  isLoadingMore: false,
  error: null,
  streamError: null,
  moreError: null,
  nextCursor: null,
  actionFor: (item) => alertAction(item, room: status),
  roomStatusFor: (item) => isRoomAlert(item) ? status : AlertRoomStatus.unknown,
  relationshipBusyIds: const {},
  onFollowBack: onFollowBack ?? (_) {},
  onUnfollow: (_) {},
  onToggleLiveAlerts: (_, _) {},
  onSetFilter: (_) {},
  onOpen: (_) {},
  onOpenProfile: (_) {},
  onMarkRead: (_) {},
  onMarkAllRead: () {},
  revealedAlertId: revealedAlertId,
  onSwipeChanged: onSwipeChanged,
  onRemove: onRemove ?? (_) {},
  onClearHistory: () {},
  onOpenSettings: () {},
  onRetry: () {},
  onRetryStream: () {},
  onLoadMore: () {},
  onEmptyAction: () {},
);
