import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/app/live_router.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/swipe_action_reveal.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/screens/live_alerts_screen.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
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

class _InviteAlertSession extends AccountSession {
  @override
  Future<String?> build() async => 'viewer';
}

class _AlertViewer extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('viewer', 'Viewer', 'viewer', 'en', ['fr'], '', null);
}

void main() {
  testWidgets(
    'alerts reconcile once per bounded burst, immediately on reconnect, and never after disposal',
    (tester) async {
      final events = StreamController<InboxSignal>();
      addTearDown(() => unawaited(events.close()));
      final api = ApiClient(
        origin: Uri.https('service.test'),
        client: MockClient((request) async => fail('Unexpected HTTP request')),
        accessToken: () async => 'fixture',
      );
      var pages = 0;
      var unread = 0;
      var dmUnread = 0;
      final container = ProviderContainer(
        overrides: [
          configurationProvider.overrideWithValue(
            const MobileConfiguration(
              'auth.test',
              'fixture',
              'https://service.test',
              'https://service.test',
              'https://rooms.test',
            ),
          ),
          sessionProvider.overrideWith(_InviteAlertSession.new),
          memberProfileProvider.overrideWith(_AlertViewer.new),
          userClientProvider.overrideWithValue(api),
          roomClientProvider.overrideWithValue(api),
          inboxEventsProvider.overrideWith((_) => events.stream),
          inboxPageProvider.overrideWith((_, cursor) async {
            pages++;
            return const InboxPage([], null);
          }),
          unreadCountProvider.overrideWith((_) async {
            unread++;
            return 0;
          }),
          dmUnreadProvider.overrideWith((_) async {
            dmUnread++;
            return 0;
          }),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(liveRouterProvider);
      router.go('/alerts');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect((pages, unread, dmUnread), (1, 1, 1));

      void alert(int id) =>
          events.add(inboxSignalFor(ServerEvent('notification', '', '$id'))!);
      void reconnect() =>
          events.add(inboxSignalFor(const ServerEvent('connected', '', null))!);
      void dm(String name) => events.add(
        inboxSignalFor(
          ServerEvent(name, '{"conversationId":"chat","type":"$name"}', null),
        )!,
      );

      alert(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      alert(2);
      alert(3);
      await tester.pump();
      expect((pages, unread, dmUnread), (1, 1, 1));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      expect((pages, unread, dmUnread), (2, 2, 1));

      alert(4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect((pages, unread, dmUnread), (3, 3, 1));

      alert(5);
      await tester.pump();
      dm('DM_READ');
      await tester.pump();
      expect((pages, unread, dmUnread), (3, 3, 1));
      dm('DM_MESSAGE_CREATED');
      await tester.pump();
      await tester.pump();
      expect((pages, unread, dmUnread), (3, 3, 2));

      reconnect();
      await tester.pump();
      await tester.pump();
      expect((pages, unread, dmUnread), (4, 4, 3));
      reconnect();
      await tester.pump();
      await tester.pump();
      expect((pages, unread, dmUnread), (5, 5, 4));
      await tester.pump(const Duration(milliseconds: 200));
      expect((pages, unread, dmUnread), (5, 5, 4));

      alert(6);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 200));
      expect((pages, unread, dmUnread), (5, 5, 4));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('preview alerts do not advertise unavailable account settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sada-nav-destination-3')));
    await tester.pumpAndSettle();
    final header = find.descendant(
      of: find.byType(AppBar),
      matching: find.byTooltip('More actions'),
    );
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(find.text('Notification settings'), findsNothing);
    expect(find.text('Clear notification history'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'mark all read is a direct native app-bar action without a duplicate menu item',
    (tester) async {
      var reads = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: _view([
              _item('new-alert', type: 'COMMENT_REPLY'),
            ], onMarkAllRead: () => reads++),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byKey(const ValueKey('alerts-mark-all-read'));
      expect(tester.widget<IconButton>(action).tooltip, 'Mark all as read');
      expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      await tester.tap(action);
      expect(reads, 1);
      final more = find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('More actions'),
      );
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(MenuItemButton, 'Mark all as read'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'digest exposes one join shortcut and relinquishes it when expanded',
    (tester) async {
      final opened = <String>[];
      final items = [
        _item('digest-live', target: 'live-room'),
        _item('digest-ended', target: 'ended-room'),
      ];
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: _view(
              items,
              roomStatusFor: (item) => item.referenceId == 'live-room'
                  ? AlertRoomStatus.live
                  : AlertRoomStatus.ended,
              onOpen: (item) => opened.add(item.id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final join = find.widgetWithText(FilledButton, 'Join room');
      expect(join, findsOneWidget);
      await tester.tap(join);
      expect(opened, ['digest-live']);
      await tester.tap(find.text('Sara started 2 rooms'));
      await tester.pumpAndSettle();
      expect(find.text('Room ended'), findsOneWidget);
      expect(join, findsOneWidget);
      final row = find.byKey(const ValueKey('alert-surface-digest-live'));
      expect(find.descendant(of: row, matching: join), findsOneWidget);
      await tester.tap(join);
      expect(opened, ['digest-live', 'digest-live']);
      await tester.tap(find.text('Sara started 2 rooms'));
      await tester.pumpAndSettle();
      expect(join, findsOneWidget);
      expect(row, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'expressive live priority is readable and stable at 200 percent RTL reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var opened = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.highContrastDark,
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: _view(
              [_item('priority', type: 'ROOM_DIRECT_INVITE')],
              status: AlertRoomStatus.live,
              onOpen: (_) => opened++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final surface = find.byKey(const ValueKey('alert-surface-priority'));
      final colors = tester.element(surface).colors;
      final material = tester.widget<Material>(surface);
      expect(material.color, colors.secondaryContainer);
      expect(material.animationDuration, Duration.zero);
      final luminance = [
        colors.secondaryContainer.computeLuminance(),
        colors.onSecondaryContainer.computeLuminance(),
      ]..sort();
      expect(
        (luminance.last + .05) / (luminance.first + .05),
        greaterThanOrEqualTo(4.5),
      );
      final join = find.descendant(
        of: surface,
        matching: find.byType(FilledButton),
      );
      final style = tester.widget<FilledButton>(join).style!;
      expect(style.sizeVariant, ButtonSizeVariant.medium);
      expect(style.animationDuration, Duration.zero);
      expect(style.shape!.resolve({WidgetState.pressed}), SadaShapes.pill);
      await tester.ensureVisible(join);
      await tester.pumpAndSettle();
      expect(join.hitTestable(), findsOneWidget);
      await tester.tap(join);
      expect(opened, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('native alert list exposes unread badge and long press menu', (
    tester,
  ) async {
    final item = _item('native', type: 'COMMENT_REPLY');
    var reads = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: _view([item], onMarkRead: (_) => reads++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('alert-content-native'));
    expect(tester.widget(row), isA<ListTile>());
    final badge = find.descendant(of: row, matching: find.byType(Badge));
    expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);
    expect(tester.getSize(badge), const Size.square(48));
    expect(
      tester
          .getRect(row)
          .contains(tester.getBottomRight(badge) - const Offset(1, 1)),
      isTrue,
    );
    final more = find.descendant(
      of: row,
      matching: find.byTooltip('More actions'),
    );
    expect(tester.getSize(more).height, greaterThanOrEqualTo(48));
    await tester.longPress(find.text('English practice'));
    await tester.pumpAndSettle();
    final markRead = find.widgetWithText(MenuItemButton, 'Mark as read');
    expect(markRead, findsOneWidget);
    await tester.tap(markRead);
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'comment alert opens only when its room is verified and uses the row action',
    (tester) async {
      final item = _item('discussion', type: 'COMMENT_REPLY');
      var opens = 0;
      var status = AlertRoomStatus.unknown;
      late StateSetter rebuild;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return _view([item], status: status, onOpen: (_) => opens++);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('English practice'));
      expect(opens, 0);
      expect(find.text('Open room'), findsNothing);
      rebuild(() => status = AlertRoomStatus.live);
      await tester.pumpAndSettle();
      expect(find.text('Open room'), findsOneWidget);
      await tester.tap(find.text('English practice'));
      expect(opens, 1);
      rebuild(() => status = AlertRoomStatus.ended);
      await tester.pumpAndSettle();
      expect(find.text('Open room'), findsNothing);
      await tester.tap(find.text('English practice'));
      expect(opens, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'recovery retains visible alerts and honors reduced motion at high contrast',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var retries = 0;
      final item = _item('loaded', type: 'COMMENT_REPLY');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SadaTheme.highContrastDark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: const TextScaler.linear(2),
              ),
              child: child!,
            ),
            home: _view(
              [item],
              loading: true,
              streamError: StateError('offline'),
              onRetryStream: () => retries++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Card), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      final row = find.byKey(const ValueKey('alert-content-loaded'));
      await tester.scrollUntilVisible(row, 150);
      expect(
        tester.getRect(row).overlaps(const Rect.fromLTWH(0, 0, 320, 720)),
        isTrue,
      );
      final retry = find.text('Try again');
      await tester.scrollUntilVisible(retry, -150);
      await tester.tap(retry);
      expect(retries, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('unread notifications from earlier days keep date context', (
    tester,
  ) async {
    final item = InboxItem.fromJson({
      'id': 'yesterday',
      'type': 'COMMENT_REPLY',
      'actorName': 'Sara',
      'createdAt': DateTime.now()
          .subtract(const Duration(days: 1))
          .toIso8601String(),
      'title': 'Previous conversation',
      'read': false,
    });
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: _view([item], filter: NotificationFilter.unread),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Previous conversation'), findsOneWidget);
  });

  test('historical events cannot look joinable without fresh availability', () {
    final room = _item('room-notification');
    final invite = _item('invite', type: 'ROOM_DIRECT_INVITE');
    final reply = _item('reply', type: 'COMMENT_REPLY');
    for (final item in [room, invite, reply]) {
      expect(
        alertAction(item, room: AlertRoomStatus.unknown),
        item == invite ? AlertAction.checkRoom : AlertAction.none,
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

  testWidgets('filtered inbox retains categories and reaches the last cursor', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const cursor = (time: '2026-12-19', id: 'next');
    final requests = <InboxCursor?>[];
    final clearRequests = <Uri>[];
    final client = MockClient((request) async {
      if (request.method == 'DELETE' &&
          request.url.path == '/api/v1/notifications') {
        clearRequests.add(request.url);
        return http.Response('', 204);
      }
      fail('Unexpected request: ${request.method} ${request.url}');
    });
    addTearDown(client.close);
    final api = ApiClient(
      origin: Uri.https('service.test'),
      client: client,
      accessToken: () async => 'fixture',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_InviteAlertSession.new),
          memberProfileProvider.overrideWith(_AlertViewer.new),
          roomClientProvider.overrideWithValue(api),
          userClientProvider.overrideWithValue(api),
          inboxEventsProvider.overrideWith((_) => const Stream.empty()),
          unreadCountProvider.overrideWith((_) async => 1),
          liveDirectoryProvider.overrideWith(
            (_, _) => Stream.value(const LiveDirectoryUpdate([], {})),
          ),
          inboxPageProvider.overrideWith((_, after) async {
            requests.add(after);
            return after == null
                ? InboxPage([
                    for (var i = 0; i < 16; i++)
                      _item('read-$i', type: 'ROOM_DIRECT_INVITE', read: true),
                  ], cursor)
                : InboxPage([
                    _item('unread', type: 'ROOM_DIRECT_INVITE'),
                  ], null);
          }),
        ],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LiveAlertsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final unread = find.byKey(const ValueKey(NotificationFilter.unread));
    final position = tester.getCenter(unread);
    await tester.drag(find.byType(ListView), const Offset(0, -490));
    await tester.pumpAndSettle();
    expect(tester.getCenter(unread), position);
    await tester.tap(unread);
    await tester.pumpAndSettle();
    final labels = tester.element(unread).l;
    expect(find.text(labels.noMatchingLoadedAlerts), findsOneWidget);
    expect(find.text(labels.caughtUp), findsNothing);
    expect(requests, [null]);
    await tester.tap(find.text(labels.showMore));
    await tester.pumpAndSettle();
    expect(requests, [null, cursor]);
    expect(find.text(labels.showMore), findsNothing);
    expect(find.byKey(const ValueKey('alert-content-unread')), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 380));
    await tester.pumpAndSettle();
    expect(requests, [null, cursor, null]);
    expect(find.text(labels.noMatchingLoadedAlerts), findsOneWidget);
    final more = find.descendant(
      of: find.byType(AppBar),
      matching: find.widgetWithIcon(IconButton, Icons.more_vert),
    );
    Future<void> openClear() async {
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.tap(find.text(labels.alertClearCategory(labels.unread)));
      await tester.pumpAndSettle();
      expect(find.text(labels.alertClearIncludesOlder), findsOneWidget);
    }

    await openClear();
    await tester.tap(find.text(labels.cancel));
    await tester.pumpAndSettle();
    expect(clearRequests, isEmpty);
    await openClear();
    await tester.tap(find.text(labels.remove).last);
    await tester.pumpAndSettle();
    expect(clearRequests.single.queryParameters, {'filter': 'unread'});
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'long swipe opens a single confirmation and never removes before approval',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sada-nav-destination-3')));
      await tester.pumpAndSettle();

      final view = find.byType(LiveAlertsView);
      final haptics = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      List<InboxItem> entries() => tester.widget<LiveAlertsView>(view).items;
      final firstId = entries().first.id;
      final initialCount = entries().length;
      final row = find.byKey(ValueKey('alert-swipe-$firstId'));
      final prompt = find.text('Remove this notification?');

      final reversing = await tester.startGesture(tester.getCenter(row));
      await reversing.moveBy(const Offset(145, 0));
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      expect(prompt, findsNothing);
      await reversing.moveBy(const Offset(-145, 0));
      await reversing.up();
      await tester.pumpAndSettle();
      expect(prompt, findsNothing);
      expect(entries(), hasLength(initialCount));

      final confirming = await tester.startGesture(tester.getCenter(row));
      await confirming.moveBy(const Offset(155, 0));
      await confirming.moveBy(const Offset(-40, 0));
      await confirming.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(haptics, List.filled(2, 'HapticFeedbackType.lightImpact'));
      expect(prompt, findsNothing);
      await confirming.up();
      await tester.pumpAndSettle();
      expect(prompt, findsOneWidget);
      expect(entries(), hasLength(initialCount));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(prompt, findsNothing);
      expect(entries(), hasLength(initialCount));

      await tester.drag(row, const Offset(155, 0));
      await tester.pumpAndSettle();
      expect(prompt, findsOneWidget);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(entries(), hasLength(initialCount - 1));
      expect(entries().map((item) => item.id), isNot(contains(firstId)));
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'demo covers the five alert types and clears only the chosen category',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userClientProvider.overrideWith(
              (_) => throw StateError('Unexpected live service in demo'),
            ),
            roomClientProvider.overrideWith(
              (_) => throw StateError('Unexpected live service in demo'),
            ),
          ],
          child: const SadaApp.preview(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sada-nav-destination-3')));
      await tester.pumpAndSettle();
      final view = find.byType(LiveAlertsView);
      expect(
        tester.widget<LiveAlertsView>(view).items.map((item) => item.type),
        containsAll([
          'HOST_WENT_LIVE',
          'ROOM_DIRECT_INVITE',
          'COMMENT_MENTION',
          'COMMENT_REPLY',
          'NEW_FOLLOWER',
        ]),
      );

      await tester.tap(find.byKey(const ValueKey(NotificationFilter.live)));
      await tester.pumpAndSettle();
      expect(find.text('Join room'), findsOneWidget);
      expect(find.text('Room ended'), findsOneWidget);
      final more = find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('More actions'),
      );
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear Rooms alerts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove').last);
      await tester.pumpAndSettle();
      final remaining = tester.widget<LiveAlertsView>(view).items;
      expect(
        remaining.map((item) => item.type),
        containsAll(['COMMENT_MENTION', 'COMMENT_REPLY', 'NEW_FOLLOWER']),
      );
      expect(
        remaining.where(isRoomAlert).map((e) => e.type),
        isNot(contains('ROOM_DIRECT_INVITE')),
      );
      expect(find.text('No room alerts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('checking an invite is on demand, read-only, and expires', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    final checks = <http.Request>[];
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      switch (request.url.path) {
        case '/api/v1/notifications':
          return http.Response(
            jsonEncode({
              'content': [
                {
                  'id': 'notice',
                  'type': 'ROOM_DIRECT_INVITE',
                  'referenceId': 'unlisted',
                  'createdAt': DateTime.now().toIso8601String(),
                  'read': false,
                  'title': 'Room invitation',
                },
              ],
            }),
            200,
          );
        case '/api/v1/notifications/unread-count':
          return http.Response('{"count":1}', 200);
        case '/api/v1/voice-rooms/unlisted':
          checks.add(request);
          expect(request.url.query, isEmpty);
          return response.future;
        default:
          fail('Unexpected endpoint: ${request.url}');
      }
    });
    addTearDown(client.close);
    final api = ApiClient(
      origin: Uri.https('service.test'),
      client: client,
      accessToken: () async => 'fixture',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_InviteAlertSession.new),
          memberProfileProvider.overrideWith(_AlertViewer.new),
          userClientProvider.overrideWithValue(api),
          roomClientProvider.overrideWithValue(api),
          inboxEventsProvider.overrideWith((_) => const Stream.empty()),
          liveDirectoryProvider.overrideWith(
            (_, _) => Stream.value(const LiveDirectoryUpdate([], {})),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LiveAlertsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final check = find.text('Check room');
    expect(checks, isEmpty);
    expect(find.text('Join room'), findsNothing);
    await tester.tap(check);
    await tester.pump();
    expect(checks, hasLength(1));
    expect(find.text('Checking room…'), findsOneWidget);
    response.complete(
      http.Response('{"id":"unlisted","status":"ACTIVE"}', 200),
    );
    await tester.pumpAndSettle();
    expect(find.text('Join room'), findsOneWidget);
    expect(checks, hasLength(1));

    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('Join room'), findsNothing);
    expect(check, findsOneWidget);
    expect(checks, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  test(
    'room checks do not turn transient failures or mismatched data into live',
    () async {
      var status = 404;
      final client = MockClient(
        (_) async => http.Response(
          status == 200 ? '{"id":"other","status":"ACTIVE"}' : '{}',
          status,
        ),
      );
      addTearDown(client.close);
      final api = RoomApi(
        ApiClient(
          origin: Uri.https('service.test'),
          client: client,
          accessToken: () async => 'fixture',
        ),
      );

      expect(
        await checkInviteRoom(api, 'requested'),
        AlertRoomStatus.unavailable,
      );
      status = 503;
      await expectLater(
        checkInviteRoom(api, 'requested'),
        throwsA(isA<ApiFailure>()),
      );
      status = 200;
      await expectLater(
        checkInviteRoom(api, 'requested'),
        throwsFormatException,
      );
    },
  );

  test('alert messaging only accepts supported types and another member', () {
    final follow = _item('follow', type: 'NEW_FOLLOWER');
    final invite = _item('invite', type: 'ROOM_DIRECT_INVITE');
    expect(canMessageAlert(follow, 'viewer'), isTrue);
    expect(canMessageAlert(invite, 'viewer'), isTrue);
    expect(canMessageAlert(follow, 'actor'), isFalse);
    expect(canMessageAlert(follow, null), isFalse);
    expect(canMessageAlert(_item('live'), 'viewer'), isFalse);
  });

  testWidgets(
    'Message opens the authorized chat and only then reads the alert',
    (tester) async {
      var openCount = 0;
      var readCount = 0;
      final client = MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/notifications':
            expect(request.method, 'GET');
            return http.Response(
              jsonEncode({
                'content': [
                  {
                    'id': 'notice',
                    'type': 'ROOM_DIRECT_INVITE',
                    'actorId': 'host',
                    'createdAt': DateTime.now().toIso8601String(),
                    'read': readCount > 0,
                    'title': 'Room invitation',
                  },
                ],
              }),
              200,
            );
          case '/api/v1/notifications/unread-count':
            return http.Response(
              jsonEncode({'count': readCount == 0 ? 1 : 0}),
              200,
            );
          case '/api/v1/dm/conversations/host':
            expect(request.method, 'POST');
            if (++openCount == 1) return http.Response('', 403);
            return http.Response(
              jsonEncode({
                'id': 'thread',
                'peerId': 'host',
                'state': 'ACTIVE',
                'incomingRequest': false,
                'lastMessageAt': '2026-12-19T12:00:00Z',
                'muted': false,
                'archived': false,
                'unreadCount': 0,
              }),
              200,
            );
          case '/api/v1/notifications/notice/read':
            expect(request.method, 'PATCH');
            expect(openCount, 2);
            readCount++;
            return http.Response('', 204);
          default:
            fail('Unexpected request: ${request.method} ${request.url}');
        }
      });
      addTearDown(client.close);
      final api = ApiClient(
        origin: Uri.https('service.test'),
        client: client,
        accessToken: () async => 'fixture',
      );
      final router = GoRouter(
        initialLocation: '/alerts',
        routes: [
          GoRoute(path: '/alerts', builder: (_, _) => const LiveAlertsScreen()),
          GoRoute(
            path: '/chat/:id',
            builder: (_, state) =>
                Scaffold(body: Text('Opened ${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_InviteAlertSession.new),
            memberProfileProvider.overrideWith(_AlertViewer.new),
            userClientProvider.overrideWithValue(api),
            roomClientProvider.overrideWithValue(api),
            inboxEventsProvider.overrideWith((_) => const Stream.empty()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final menu = find.descendant(
        of: find.byKey(const ValueKey('notice')),
        matching: find.byTooltip('More actions'),
      );
      Future<void> message() async {
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(MenuItemButton, 'Message'));
        await tester.pumpAndSettle();
      }

      expect(openCount, 0);
      await message();
      expect(openCount, 1);
      expect(readCount, 0);
      expect(find.text('Opened thread'), findsNothing);
      await message();
      expect(openCount, 2);
      expect(readCount, 1);
      expect(find.text('Opened thread'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Alerts opens its preferences directly and Back restores the inbox',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var privateMessages = true;
      final patches = <Object?>[];
      final client = MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/notifications':
            expect(request.method, 'GET');
            return http.Response('{"content":[]}', 200);
          case '/api/v1/notifications/unread-count':
          case '/api/v1/dm/unread-count':
            expect(request.method, 'GET');
            return http.Response('{"count":0}', 200);
          case '/api/v1/users/me/preferences':
            if (request.method == 'PATCH') {
              patches.add(jsonDecode(request.body));
              privateMessages = false;
            } else {
              expect(request.method, 'GET');
            }
            return http.Response(
              jsonEncode({
                'theme': 'DARK',
                'uiLanguage': 'ar',
                'notifications': {'privateMessages': privateMessages},
              }),
              200,
            );
          default:
            fail('Unexpected request: ${request.method} ${request.url}');
        }
      });
      addTearDown(client.close);
      final api = ApiClient(
        origin: Uri.https('service.test'),
        client: client,
        accessToken: () async => 'fixture',
      );
      final container = ProviderContainer(
        overrides: [
          configurationProvider.overrideWithValue(
            const MobileConfiguration(
              'auth.test',
              'fixture',
              'https://service.test',
              'https://service.test',
              'https://rooms.test',
            ),
          ),
          sessionProvider.overrideWith(_InviteAlertSession.new),
          memberProfileProvider.overrideWith(_AlertViewer.new),
          userClientProvider.overrideWithValue(api),
          roomClientProvider.overrideWithValue(api),
          inboxEventsProvider.overrideWith((_) => const Stream.empty()),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(liveRouterProvider);
      router.go('/alerts');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            theme: SadaTheme.dark,
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final strings = tester.element(find.byType(LiveAlertsView)).l;
      final unread = find.byKey(const ValueKey(NotificationFilter.unread));
      await tester.ensureVisible(unread);
      await tester.tap(unread);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(unread).selected, isTrue);
      await tester.tap(find.byTooltip(strings.moreActions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.notificationSettings));
      await tester.pumpAndSettle();
      expect(find.text(strings.notificationSettings), findsOneWidget);
      expect(find.text(strings.appearance), findsNothing);
      expect(find.text(strings.settingsAccount), findsNothing);
      expect(patches, isEmpty);
      final messages = find.widgetWithText(
        SwitchListTile,
        strings.privateMessageAlerts,
      );
      await tester.tap(messages);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(messages).value, isFalse);
      expect(patches, [
        {
          'notifications': {'privateMessages': false},
        },
      ]);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(LiveAlertsView), findsOneWidget);
      expect(tester.widget<ChoiceChip>(unread).selected, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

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
        refreshToken: null,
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
      var host = _item('a');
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
      final hostSurface = find.byKey(const ValueKey('alert-surface-a'));
      final colors = tester.element(hostSurface).colors;
      expect(
        tester.widget<Material>(hostSurface).color,
        isNot(colors.surfaceContainerLow),
      );
      rebuild(() => host = _item('a', read: true));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Material>(hostSurface).color,
        colors.surfaceContainerLow,
      );
      final liveMarks = find.byWidgetPredicate(
        (widget) =>
            widget is SadaAccentIcon &&
            widget.accent == SadaAccent.coral &&
            widget.icon == Icons.graphic_eq,
      );
      final coralMarks = find.byWidgetPredicate(
        (widget) =>
            widget is SadaAccentIcon &&
            widget.accent == SadaAccent.coral &&
            widget.icon == Icons.person_add_alt_outlined,
      );
      expect(liveMarks, findsOneWidget);
      expect(coralMarks, findsOneWidget);
      await tester.tap(find.text('Follow back'));
      expect(followCount, 1);

      final availabilityMotion = find.descendant(
        of: find.byType(SadaStateArrival),
        matching: find.byType(CustomPaint),
      );
      expect(availabilityMotion, findsNothing);
      rebuild(() => roomStatus = AlertRoomStatus.live);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      expect(availabilityMotion, findsOneWidget);
      await tester.pumpAndSettle();
      expect(availabilityMotion, findsNothing);
      expect(find.widgetWithText(FilledButton, 'Join room'), findsOneWidget);
      expect(
        tester.widget<Material>(hostSurface).shape,
        SadaShapes.expressiveSurface,
      );
      expect(
        tester.widget<Material>(hostSurface).color,
        colors.secondaryContainer,
      );
      final join = find.widgetWithText(FilledButton, 'Join room');
      expect(
        tester.widget<FilledButton>(join).style!.sizeVariant,
        ButtonSizeVariant.medium,
      );
      expect(tester.getSize(join).height, greaterThanOrEqualTo(56));
      expect(
        tester.getTopLeft(find.text('Join room')).dx,
        lessThan(tester.getCenter(hostSurface).dx),
      );
      expect(liveMarks, findsOneWidget);
      expect(coralMarks, findsOneWidget);
      rebuild(() => roomStatus = AlertRoomStatus.ended);
      await tester.pump();
      expect(availabilityMotion, findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Join room'), findsNothing);
      expect(find.textContaining('Room ended'), findsOneWidget);
      expect(
        tester.widget<Material>(hostSurface).shape,
        isNot(SadaShapes.expressiveSurface),
      );
      expect(
        tester.widget<Material>(hostSurface).color,
        colors.surfaceContainerLow,
      );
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
      final row = find.byKey(const ValueKey('social'));
      final labels = tester.element(row).l;
      final more = find.descendant(
        of: row,
        matching: find.widgetWithIcon(IconButton, Icons.more_horiz),
      );
      await tester.ensureVisible(more);
      await tester.pumpAndSettle();
      expect(more.hitTestable(), findsOneWidget);
      await tester.tap(more);
      await tester.pumpAndSettle();
      final remove = find.widgetWithText(MenuItemButton, labels.remove);
      expect(remove, findsOneWidget);
      final markRead = find.widgetWithText(MenuItemButton, labels.markOneRead);
      final profile = find.widgetWithText(MenuItemButton, labels.profile);
      expect(markRead, findsOneWidget);
      expect(profile, findsOneWidget);
      final theme = tester.element(remove).colors;
      final markReadStyle = tester.widget<MenuItemButton>(markRead).style!;
      final profileStyle = tester.widget<MenuItemButton>(profile).style!;
      final removeStyle = tester.widget<MenuItemButton>(remove).style!;
      expect(markReadStyle.shape!.resolve({}), SadaShapes.small);
      expect(profileStyle.backgroundColor!.resolve({}), Colors.transparent);
      expect(removeStyle.backgroundColor!.resolve({}), Colors.transparent);
      expect(removeStyle.foregroundColor!.resolve({}), theme.error);
      expect(find.byType(Divider), findsOneWidget);
      final trigger = tester.widget<IconButton>(more);
      expect(
        trigger.style!.foregroundColor!.resolve({WidgetState.selected}),
        theme.primary,
      );
      final removeBounds = tester.getRect(remove);
      expect(removeBounds.left, greaterThanOrEqualTo(Space.md));
      expect(removeBounds.right, lessThanOrEqualTo(320 - Space.md));
      expect(removeBounds.height, greaterThanOrEqualTo(Space.xxxxl));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(remove, findsNothing);
      expect(tester.widget<IconButton>(more).focusNode!.hasFocus, isTrue);
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  for (final (language, reduceMotion) in [
    ('en', false),
    ('ar', false),
    ('en', true),
  ]) {
    testWidgets(
      'alert right-swipe reveals one icon without deleting ($language, reduced=$reduceMotion)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 700);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        AlertSwipe? open;
        final reads = <String>[];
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
              locale: Locale(language),
              theme: SadaTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduceMotion),
                child: child!,
              ),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: StatefulBuilder(
                builder: (context, update) => _view(
                  items,
                  revealedAlert: open,
                  onSwipeChanged: (id, side) => update(() {
                    if (side != null) {
                      open = (id: id, side: side);
                    } else if (open?.id == id) {
                      open = null;
                    }
                  }),
                  onMarkRead: (item) => update(() {
                    reads.add(item.id);
                    items[0] = _item(
                      'one',
                      type: 'ROOM_DIRECT_INVITE',
                      read: true,
                    );
                  }),
                  onRemove: (item) => removals.add(item.id),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final first = find.byKey(const ValueKey('alert-swipe-one'));
        final second = find.byKey(const ValueKey('alert-swipe-two'));
        final label = tester.element(first).l.alertSwipeRemove;
        final action = find.byTooltip(label);
        final icon = find.byIcon(Icons.delete_outline);
        final initialLeft = tester
            .getTopLeft(find.byKey(const ValueKey('alert-surface-one')))
            .dx;
        expect(action, findsNothing);

        final markRead = find.byTooltip(tester.element(first).l.markOneRead);
        await tester.drag(first, const Offset(-100, 0));
        await tester.pumpAndSettle();
        expect(action, findsNothing);
        expect(markRead.hitTestable(), findsOneWidget);
        expect(reads, isEmpty);
        await tester.tap(markRead);
        await tester.pumpAndSettle();
        expect(reads, ['one']);
        expect(open, isNull);
        await tester.drag(first, const Offset(-100, 0));
        await tester.pumpAndSettle();
        expect(markRead, findsNothing);
        expect(removals, isEmpty);

        final touch = await tester.startGesture(tester.getCenter(first));
        await touch.moveBy(const Offset(28, 0));
        await tester.pump();
        expect(open, isNull);
        expect(icon, findsOneWidget);
        // The stadium is exposed by the row's movement, not a separate fade.
        expect(
          find.ancestor(of: icon, matching: find.byType(Opacity)),
          findsNothing,
        );
        expect(icon.hitTestable(), findsNothing);
        expect(removals, isEmpty);
        await touch.moveBy(const Offset(22, 0));
        await touch.up();
        await tester.pump();
        expect(open?.id, 'one');
        expect(
          icon.hitTestable(),
          reduceMotion ? findsOneWidget : findsNothing,
        );
        await tester.pumpAndSettle();
        expect(action, findsOneWidget);
        expect(open?.id, 'one');
        expect(icon, findsOneWidget);
        expect(find.text(label), findsNothing);
        expect(tester.getCenter(icon).dx, lessThan(initialLeft + 64));
        expect(removals, isEmpty);

        await tester.drag(first, const Offset(-100, 0));
        await tester.pumpAndSettle();
        expect(open, isNull);
        expect(removals, isEmpty);

        await tester.drag(first, const Offset(100, 0));
        await tester.pumpAndSettle();
        expect(open?.id, 'one');

        await tester.drag(second, const Offset(100, 0));
        await tester.pumpAndSettle();
        expect(action, findsOneWidget);
        expect(open?.id, 'two');
        expect(removals, isEmpty);

        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(removals, ['two']);
        expect(open, isNull);
        expect(action, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

LiveAlertsView _view(
  List<InboxItem> items, {
  AlertRoomStatus status = AlertRoomStatus.unknown,
  AlertRoomStatus Function(InboxItem)? roomStatusFor,
  VoidCallback? onMarkAllRead,
  NotificationFilter filter = NotificationFilter.all,
  ValueChanged<InboxItem>? onFollowBack,
  ValueChanged<InboxItem>? onOpen,
  bool loading = false,
  Object? streamError,
  VoidCallback? onRetryStream,
  AlertSwipe? revealedAlert,
  void Function(String, SwipeRevealSide?)? onSwipeChanged,
  ValueChanged<InboxItem>? onMarkRead,
  ValueChanged<InboxItem>? onRemove,
}) => LiveAlertsView(
  items: items,
  imageOrigin: Uri.parse('https://example.test'),
  filter: filter,
  unreadCount: items.length,
  busy: false,
  isLoading: loading,
  isLoadingMore: false,
  error: null,
  streamError: streamError,
  moreError: null,
  nextCursor: null,
  actionFor: (item) =>
      alertAction(item, room: roomStatusFor?.call(item) ?? status),
  roomStatusFor: (item) => isRoomAlert(item)
      ? (roomStatusFor?.call(item) ?? status)
      : AlertRoomStatus.unknown,
  relationshipBusyIds: const {},
  onFollowBack: onFollowBack ?? (_) {},
  onUnfollow: (_) {},
  onToggleLiveAlerts: (_, _) {},
  onSetFilter: (_) {},
  onOpen: onOpen ?? (_) {},
  onOpenProfile: (_) {},
  onMarkRead: onMarkRead ?? (_) {},
  onMarkAllRead: onMarkAllRead ?? () {},
  revealedAlert: revealedAlert,
  onSwipeChanged: onSwipeChanged,
  onRemove: onRemove ?? (_) {},
  onClearHistory: () {},
  onOpenSettings: () {},
  onRetry: () {},
  onRetryStream: onRetryStream ?? () {},
  onLoadMore: () {},
  onEmptyAction: () {},
);
