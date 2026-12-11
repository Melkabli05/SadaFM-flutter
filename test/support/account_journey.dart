import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';

class TestLogin implements NativeAuth {
  @override
  final config = const MobileConfiguration(
    'tenant.test',
    'native',
    'aud',
    'https://user.test',
    'https://rooms.test',
  );
  @override
  Future<String?> restore() async => null;
  @override
  Future<String> signIn() async => 'account';
  @override
  Future<void> signOut() async {}
  @override
  Future<String> token(String subject) async => 'test-access';
}

Future<void> accountJourney(WidgetTester tester) async {
  final login = TestLogin();
  Map<String, dynamic>? profile;
  final notices = [
    for (final (id, type) in [
      ('invite', 'ROOM_DIRECT_INVITE'),
      ('follower', 'NEW_FOLLOWER'),
    ])
      <String, dynamic>{
        'id': id,
        'type': type,
        'actorName': 'Hana',
        'actorId': 'hana',
        'referenceId': 'ended',
        'read': false,
        'createdAt': '2026-12-10T12:00:00Z',
      },
  ];
  final deleted = <String>[];
  final inboxRequests = <String>[];
  final client = MockClient((r) async {
    final path = r.url.path;
    if (path.contains('/notifications')) {
      inboxRequests.add('${r.method} ${r.url.path} ${r.url.query}');
    }
    if (path == '/api/v1/users/me') {
      if (r.method == 'POST') {
        final input = jsonDecode(r.body);
        profile = {
          'id': 'member',
          'username': 'salma',
          'displayName': input['displayName'],
          'nativeLanguage': input['nativeLanguage'],
          'learningLanguages': [],
        };
      }
      if (profile == null) {
        return http.Response(
          '{"type":"urn:SadaFM:user:problem:user-not-found"}',
          404,
        );
      }
      return http.Response(jsonEncode(profile), r.method == 'POST' ? 201 : 200);
    }
    if (path.endsWith('/preferences')) {
      return http.Response('{"theme":"SYSTEM","uiLanguage":"en"}', 200);
    }
    if (path.endsWith('/unread-count')) {
      return http.Response(
        jsonEncode({'count': notices.where((n) => n['read'] == false).length}),
        200,
      );
    }
    if (path == '/api/v1/notifications') {
      if (r.method == 'DELETE') {
        deleted.add(r.url.queryParameters['filter'] ?? 'missing filter');
        notices.clear();
        return http.Response('', 204);
      }
      return http.Response(jsonEncode({'content': notices}), 200);
    }
    if (r.method == 'PATCH' && path.endsWith('/invite/read')) {
      notices.first['read'] = true;
      return http.Response('', 204);
    }
    if (r.method == 'DELETE' && path.endsWith('/invite')) {
      deleted.add('invite');
      notices.removeAt(0);
      return http.Response('', 204);
    }
    if (path == '/api/v1/voice-rooms/ended' && r.method == 'GET') {
      return http.Response(
        '{"type":"urn:SadaFM:live-communication:problem:voice-room-not-found"}',
        404,
      );
    }
    fail('Unexpected HTTP request: ${r.method} $path');
  });
  final api = ApiClient(
    origin: Uri.https('mock.test'),
    client: client,
    accessToken: () async => 'test-access',
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        configurationProvider.overrideWithValue(login.config),
        nativeAuthProvider.overrideWithValue(login),
        userClientProvider.overrideWithValue(api),
        roomClientProvider.overrideWithValue(api),
        inboxEventsProvider.overrideWith((_) => const Stream.empty()),
        liveDirectoryProvider.overrideWith(
          (_) => Stream.value([
            const ListedRoom('r', 'A real conversation', '', 'fr', null, 1),
          ]),
        ),
      ],
      child: const SadaApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).first, 'Salma');
  Future<void> choose(String label, String option) async {
    final field = find.byWidgetPredicate(
      (w) =>
          w is DropdownButtonFormField<String> &&
          w.decoration.labelText == label,
    );
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  await choose('Native', 'French');
  await choose('Gender', 'Female');
  final submit = find.widgetWithText(FilledButton, 'Create your profile');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
  expect(find.text('A real conversation'), findsOneWidget);
  await tester.tap(find.text('Alerts').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Hana invited you to a room'));
  await tester.pumpAndSettle();
  expect(find.text('Room ended'), findsOneWidget);
  expect(notices.first['read'], true);
  await tester.pageBack();
  await tester.pumpAndSettle();
  Future<void> waitFor(Finder target) async {
    for (var frame = 0; frame < 60 && target.evaluate().isEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      target,
      findsOneWidget,
      reason:
          'Inbox requests: $inboxRequests. '
          'Visible text: ${tester.widgetList<Text>(find.byType(Text)).map((w) => w.data).join(", ")}',
    );
  }

  Future<void> tapText(String value) async {
    await tester.tap(find.text(value).last);
    await tester.pumpAndSettle();
  }

  Future<void> openAlertActions() async {
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Hana invited you to a room'),
        matching: find.byType(PopupMenuButton<String>),
      ),
    );
    await tester.pumpAndSettle();
    await tapText('Remove');
  }

  await openAlertActions();
  await tapText('Cancel');
  expect(deleted, isEmpty);
  await openAlertActions();
  await tapText('Remove');
  expect(deleted, ['invite']);
  expect(find.text('Hana invited you to a room'), findsNothing);
  await tester.tap(
    find.descendant(
      of: find.byType(AppBar).last,
      matching: find.byType(PopupMenuButton<String>),
    ),
  );
  await tester.pumpAndSettle();
  await tapText('Clear notification history');
  await waitFor(find.text('Remove all notifications?'));
  await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
  await waitFor(find.text('No notifications in this category'));
  expect(deleted, ['invite', 'all']);
  expect(find.text('No notifications in this category'), findsOneWidget);
  await tester.tap(find.text('Profile').last);
  await tester.pumpAndSettle();
  expect(find.text('Salma'), findsOneWidget);
  final logout = find.widgetWithText(TextButton, 'Sign out');
  await tester.drag(find.byType(ListView).last, const Offset(0, -550));
  await tester.pumpAndSettle();
  await tester.ensureVisible(logout);
  await tester.pumpAndSettle();
  await tester.tap(logout);
  await tester.pumpAndSettle();
  expect(find.text('Sign in'), findsOneWidget);
  expect(find.text('Salma'), findsNothing);
}
