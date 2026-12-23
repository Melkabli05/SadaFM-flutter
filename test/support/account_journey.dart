import 'dart:convert';

import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/account_profile_view.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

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
  Future<String> signIn({bool createAccount = false}) async => 'account';
  @override
  Future<void> signOut() async {}
  @override
  Future<String> token(String subject) async => 'test-access';
  @override
  Future<Map<String, String>> requestHeaders(
    String subject,
    Uri uri,
    String method,
  ) async => {'Authorization': 'DPoP test-access', 'DPoP': 'test-proof'};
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
  var accountDeletes = 0;
  var preferenceResetCount = 0;
  var profilePatchResponseLost = false;
  var failUsernameAvailabilityOnce = true;
  var followingLiveNotificationsMuted = false;
  var loseLiveNotificationPatchResponse = true;
  final usernameChecks = <String>[];
  final inboxRequests = <String>[];
  final preferences = <String, dynamic>{
    'theme': 'SYSTEM',
    'uiLanguage': 'en',
    'privacy': {'allowRoomInvites': 'EVERYONE', 'showOnlineStatus': true},
    'notifications': {
      'hostWentLive': true,
      'roomDirectInvite': true,
      'commentMentions': true,
      'newFollower': true,
      'privateMessages': true,
      'messageRequests': true,
    },
  };
  final preferenceWrites = <Map<String, dynamic>>[];
  final client = MockClient((r) async {
    final path = r.url.path;
    if (path.contains('/notifications')) {
      inboxRequests.add('${r.method} ${r.url.path} ${r.url.query}');
    }
    if (path == '/api/v1/users/me' && r.method == 'DELETE') {
      accountDeletes++;
      profile = null;
      throw http.ClientException('response lost after account deletion');
    }
    if (path == '/api/v1/users/username-available' && r.method == 'GET') {
      final candidate = r.url.queryParameters['username']!;
      usernameChecks.add(candidate);
      if (candidate == 'already.used') {
        return http.Response(
          jsonEncode({'username': candidate, 'available': false}),
          200,
        );
      }
      if (failUsernameAvailabilityOnce) {
        failUsernameAvailabilityOnce = false;
        return http.Response('{"type":"temporary-error"}', 503);
      }
      return http.Response(
        jsonEncode({'username': candidate, 'available': true}),
        200,
      );
    }
    if (path == '/api/v1/users/member/following' && r.method == 'GET') {
      return http.Response(
        jsonEncode({
          'content': [
            {
              'id': 'hana',
              'username': 'hana',
              'displayName': 'Hana',
              'avatarUrl': null,
              'countryCode': 'MA',
              'nativeLanguage': 'ar',
              'followedByMe': true,
              'followsMe': false,
            },
          ],
          'page': 0,
          'size': 20,
          'total': 1,
        }),
        200,
      );
    }
    if (path == '/api/v1/users/hana/follow/live-notifications') {
      if (r.method == 'GET') {
        return http.Response(
          jsonEncode({'muted': followingLiveNotificationsMuted}),
          200,
        );
      }
      followingLiveNotificationsMuted =
          (jsonDecode(r.body) as Map<String, dynamic>)['muted'] as bool;
      if (loseLiveNotificationPatchResponse) {
        loseLiveNotificationPatchResponse = false;
        throw http.ClientException('response lost after live alert update');
      }
      return http.Response('', 204);
    }
    if (path == '/api/v1/users/me/languages' && r.method == 'POST') {
      final input = jsonDecode(r.body) as Map<String, dynamic>;
      final code = input['languageCode'];
      final learning = profile!['learningLanguages'] as List;
      final index = learning.indexWhere(
        (entry) => entry['languageCode'] == code,
      );
      final entry = {
        'languageCode': code,
        'proficiencyLevel': input['proficiencyLevel'],
      };
      if (index == -1) {
        learning.add(entry);
      } else {
        learning[index] = entry;
      }
      return http.Response(
        jsonEncode({
          'userId': 'member',
          'nativeLanguages': [profile!['nativeLanguage']],
          'learningLanguages': profile!['learningLanguages'],
        }),
        200,
      );
    }
    if (path == '/api/v1/users/me/languages' && r.method == 'GET') {
      return http.Response(
        jsonEncode({
          'userId': 'member',
          'nativeLanguages': [profile!['nativeLanguage']],
          'learningLanguages': profile!['learningLanguages'],
        }),
        200,
      );
    }
    if (path.startsWith('/api/v1/users/me/languages/') &&
        r.method == 'DELETE') {
      final code = path.split('/').last;
      (profile!['learningLanguages'] as List).removeWhere(
        (entry) => entry['languageCode'] == code,
      );
      return http.Response(
        jsonEncode({
          'userId': 'member',
          'nativeLanguages': [profile!['nativeLanguage']],
          'learningLanguages': profile!['learningLanguages'],
        }),
        200,
      );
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
          'createdAt': '2024-06-11T00:00:00Z',
          'socialStats': {
            'followerCount': 2,
            'followingCount': 1,
            'followedByMe': false,
            'followsMe': false,
          },
        };
      }
      if (r.method == 'PATCH') {
        profile!.addAll(jsonDecode(r.body) as Map<String, dynamic>);
        if (!profilePatchResponseLost) {
          profilePatchResponseLost = true;
          throw http.ClientException('response lost after profile update');
        }
      }
      if (profile == null) {
        return http.Response(
          '{"type":"urn:SadaFM:user:problem:user-not-found"}',
          404,
        );
      }
      final response = Map<String, dynamic>.from(profile!);
      if (r.method == 'POST') response.remove('socialStats');
      return http.Response(
        jsonEncode(response),
        r.method == 'POST' ? 201 : 200,
      );
    }
    if (path.endsWith('/preferences')) {
      if (r.method == 'PATCH') {
        final update = jsonDecode(r.body) as Map<String, dynamic>;
        preferenceWrites.add(update);
        for (final section in ['privacy', 'notifications']) {
          if (update[section] is Map) {
            final current = Map<String, dynamic>.from(
              preferences[section] as Map,
            )..addAll(update[section] as Map<String, dynamic>);
            preferences[section] = current;
          } else if (update.containsKey(section)) {
            preferences[section] = update[section];
          }
        }
        for (final key in ['theme', 'uiLanguage']) {
          if (update.containsKey(key)) preferences[key] = update[key];
        }
      } else if (r.method == 'DELETE') {
        preferenceResetCount++;
        preferences.addAll({
          'theme': 'SYSTEM',
          'uiLanguage': 'en',
          'privacy': {'allowRoomInvites': 'EVERYONE', 'showOnlineStatus': true},
          'notifications': {
            'hostWentLive': true,
            'roomDirectInvite': true,
            'commentMentions': true,
            'newFollower': true,
            'privateMessages': true,
            'messageRequests': true,
          },
        });
      }
      return http.Response(jsonEncode(preferences), 200);
    }
    if (path == '/api/v1/dm/unread-count') {
      return http.Response(jsonEncode({'unreadConversations': 0}), 200);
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
          (_, language) => Stream.value(
            const LiveDirectoryUpdate(
              [ListedRoom('r', 'A real conversation', '', 'fr', null, 1)],
              {'ended'},
            ),
          ),
        ),
      ],
      child: const SadaApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).first, 'Salma');
  await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Female'));
  await tester.tap(find.widgetWithText(ChoiceChip, 'Female'));
  final primary = find.byKey(const ValueKey('onboarding-primary'));
  await tester.tap(primary);
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const ValueKey('onboarding-native')));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const ValueKey('language-picker-search')),
    'French',
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('language-option-fr')));
  await tester.pumpAndSettle();
  await tester.tap(primary);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Finish setup'));
  await tester.pumpAndSettle();
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(SadaApp)),
  );
  final voice = container.read(liveVoiceProvider)..roomId = 'layout-check-room';
  voice.notifyListeners();
  await tester.pumpAndSettle();
  final roomBar = tester.getRect(
    find.byKey(const ValueKey('live-room-return-bar')),
  );
  final navigation = find.byType(SadaPlatformNavigation);
  final navigationBar = tester.getRect(navigation);
  expect(roomBar.bottom, lessThanOrEqualTo(navigationBar.top));
  tester.view.physicalSize = const Size(1000, 800);
  await tester.pumpAndSettle();
  final wideRoomBar = tester.getRect(
    find.byKey(const ValueKey('live-room-return-bar')),
  );
  final navigationRail = tester.getRect(find.byType(NavigationRail));
  expect(wideRoomBar.left, greaterThanOrEqualTo(navigationRail.right));
  tester.view.physicalSize = const Size(390, 844);
  await tester.pumpAndSettle();
  voice.roomId = null;
  voice.notifyListeners();
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('A real conversation'),
    300,
    scrollable: find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  expect(find.text('A real conversation'), findsOneWidget);
  await tester.tap(find.byKey(const ValueKey('sada-nav-destination-3')));
  await tester.pumpAndSettle();
  Future<void> selectAlertFilter(String label) async {
    final target = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  await selectAlertFilter('Rooms');
  expect(find.text('Hana invited you to a room'), findsOneWidget);
  await selectAlertFilter('Social');
  expect(find.text('Hana invited you to a room'), findsNothing);
  expect(find.text('Hana followed you'), findsOneWidget);
  await selectAlertFilter('All');
  final inviteRow = find.byKey(const ValueKey('invite'));
  expect(
    find.descendant(of: inviteRow, matching: find.text('Room ended')),
    findsOneWidget,
  );
  expect(
    find.descendant(of: inviteRow, matching: find.text('Join')),
    findsNothing,
  );
  final inviteActions = find.descendant(
    of: inviteRow,
    matching: find.byTooltip('More actions'),
  );
  await tester.tap(inviteActions);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Mark as read'));
  await tester.pumpAndSettle();
  expect(notices.first['read'], true);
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

  Future<void> tapLanguageAction(String value) async {
    await tester.tap(find.text(value).last);
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> openAlertActions() async {
    await tester.tap(inviteActions);
    await tester.pumpAndSettle();
    await tapText('Remove');
  }

  final inviteSwipe = find.byKey(const ValueKey('alert-swipe-invite'));
  // The Alerts inbox deliberately uses a physical rightward Remove swipe.
  await tester.drag(inviteSwipe, const Offset(110, 0));
  await tester.pumpAndSettle();
  expect(deleted, isEmpty);
  final removeAlert = find.byTooltip('Remove alert');
  expect(removeAlert.hitTestable(), findsOneWidget);
  await tester.tap(removeAlert);
  await tester.pumpAndSettle();
  await tapText('Cancel');
  expect(deleted, isEmpty);
  await openAlertActions();
  await tapText('Remove');
  expect(deleted, ['invite']);
  expect(find.text('Hana invited you to a room'), findsNothing);
  await tester.tap(
    find.descendant(
      of: find.byType(AppBar).last,
      matching: find.byType(SadaContextMenu),
    ),
  );
  await tester.pumpAndSettle();
  await tapText('Clear notification history');
  await waitFor(find.text('Remove all notifications?'));
  await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
  await waitFor(find.text('No alerts yet'));
  expect(deleted, ['invite', 'all']);
  expect(find.text('No alerts yet'), findsOneWidget);
  await tester.tap(find.byKey(const ValueKey('sada-nav-destination-4')));
  await tester.pumpAndSettle();
  expect(find.text('Salma'), findsOneWidget);
  expect(
    container.read(memberProfileProvider).value?.createdAt,
    isNotNull,
    reason: 'The created profile should retain its server member date.',
  );
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('profile-followers')),
      matching: find.text('2'),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('profile-following')),
      matching: find.text('1'),
    ),
    findsOneWidget,
  );
  final memberSince = find.textContaining('Member since');
  final profileScrollable = find
      .descendant(
        of: find.byType(AccountProfileView),
        matching: find.byType(Scrollable),
      )
      .first;
  final profileScrollPosition = tester
      .state<ScrollableState>(profileScrollable)
      .position;
  profileScrollPosition.jumpTo(profileScrollPosition.maxScrollExtent);
  await tester.pumpAndSettle();
  expect(memberSince, findsOneWidget);
  expect(find.textContaining('Add a short bio'), findsOneWidget);
  expect(find.byTooltip('Manage learning language'), findsNothing);
  profileScrollPosition.jumpTo(profileScrollPosition.minScrollExtent);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Following').last);
  await waitFor(find.text('Hana'));
  await tester.tap(find.byTooltip('More actions').last);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(MenuItemButton, 'Live alerts'));
  await waitFor(find.text('Get notified when Hana starts a room.'));
  await waitFor(find.byType(SwitchListTile));
  await tester.ensureVisible(find.byType(SwitchListTile));
  await tester.pumpAndSettle();
  expect(
    tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
    true,
  );
  await tester.tap(find.byType(SwitchListTile));
  await tester.pumpAndSettle();
  expect(followingLiveNotificationsMuted, true);
  expect(
    tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
    false,
  );
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  await tester.pageBack();
  await tester.pumpAndSettle();
  await tester.drag(find.byType(ListView).last, const Offset(0, 900));
  await tester.pumpAndSettle();
  await tapText('Edit profile');
  final usernameField = find.byKey(const ValueKey('profile-username'));
  await tester.enterText(usernameField, 'ab');
  await tester.pump();
  expect(
    find.text('Enter 3–30 lowercase letters, numbers, dots or underscores.'),
    findsOneWidget,
  );
  await tester.enterText(usernameField, 'already.used');
  await waitFor(find.text('This username is already in use.'));
  expect(
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
        .onPressed,
    isNull,
  );
  await tester.enterText(usernameField, 'salma.languages');
  await waitFor(
    find.text('Couldn’t check availability. Try again when you’re connected.'),
  );
  await tester.tap(find.byTooltip('Try again').last);
  await waitFor(find.text('This username is available.'));
  expect(usernameChecks, [
    'already.used',
    'salma.languages',
    'salma.languages',
  ]);
  final saveProfile = find.widgetWithText(FilledButton, 'Save');
  await tester.ensureVisible(saveProfile);
  await tester.pumpAndSettle();
  await tester.tap(saveProfile);
  await tester.pumpAndSettle();
  expect(profile!['username'], 'salma.languages');
  expect(find.text('@salma.languages'), findsOneWidget);
  await tester.ensureVisible(find.text('Add language').last);
  await tester.pumpAndSettle();
  await tapText('Add language');
  await tester.enterText(
    find.byKey(const ValueKey('language-picker-search')),
    'German',
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('language-option-de')));
  await tester.pumpAndSettle();
  await waitFor(
    find.descendant(
      of: find.byType(ProfileLanguageTile),
      matching: find.text('German'),
    ),
  );
  expect(profile!['learningLanguages'].single['languageCode'], 'de');
  final languageMenu = find.byTooltip('Manage learning language');
  await tester.ensureVisible(languageMenu);
  await tester.tap(languageMenu);
  await tester.pumpAndSettle();
  await tapLanguageAction('Fluent');
  expect(profile!['learningLanguages'].single['proficiencyLevel'], 'FLUENT');
  await tester.ensureVisible(languageMenu);
  await tester.tap(languageMenu);
  await tester.pumpAndSettle();
  await tapLanguageAction('Remove from my languages');
  expect(profile!['learningLanguages'], isEmpty);
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
  final privacySettings = find.byKey(
    const ValueKey('settings-category-privacy'),
  );
  await waitFor(privacySettings);
  await tester.ensureVisible(privacySettings);
  await tester.tap(privacySettings);
  await tester.pumpAndSettle();
  await waitFor(find.text('Who can invite you'));
  Future<void> selectInvitePolicy(String label) async {
    final option = find.ancestor(
      of: find.text(label),
      matching: find.byType(RadioListTile<RoomInvitePolicy>),
    );
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
  }

  await selectInvitePolicy('People you follow');
  await tester.ensureVisible(find.text('Show your online status'));
  await tester.tap(find.text('Show your online status'));
  await tester.pumpAndSettle();
  expect(preferences['privacy'], {
    'allowRoomInvites': 'FOLLOWING',
    'showOnlineStatus': false,
  });
  await selectInvitePolicy('Nobody');
  expect(preferences['privacy']['allowRoomInvites'], 'NOBODY');
  await selectInvitePolicy('Everyone');
  expect(preferences['privacy']['allowRoomInvites'], 'EVERYONE');
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(const ValueKey('settings-category-notifications')),
  );
  await tester.pumpAndSettle();
  Future<void> toggleAlert(String label) async {
    final tile = find.ancestor(
      of: find.text(label),
      matching: find.byType(SwitchListTile),
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(tile.hitTestable(), findsOneWidget);
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  await toggleAlert('Mentions');
  expect(preferences['notifications']['commentMentions'], false);
  expect(preferenceWrites[0]['privacy'], {'allowRoomInvites': 'FOLLOWING'});
  expect(preferenceWrites[1]['privacy'], {'showOnlineStatus': false});
  expect(preferenceWrites[2]['privacy'], {'allowRoomInvites': 'NOBODY'});
  expect(preferenceWrites[3]['privacy'], {'allowRoomInvites': 'EVERYONE'});
  expect(preferenceWrites[4]['notifications'], {'commentMentions': false});
  await toggleAlert('Message request alerts');
  expect(preferences['notifications']['messageRequests'], false);
  expect(preferenceWrites[5]['notifications'], {'messageRequests': false});
  await toggleAlert('Private message alerts');
  expect(preferences['notifications']['privateMessages'], false);
  expect(preferenceWrites[6]['notifications'], {'privateMessages': false});
  final requestTile = find.ancestor(
    of: find.text('Message request alerts'),
    matching: find.byType(SwitchListTile),
  );
  expect(tester.widget<SwitchListTile>(requestTile).onChanged, isNull);
  expect(preferences['notifications']['messageRequests'], false);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  final account = find.byKey(const ValueKey('settings-category-account'));
  await tester.ensureVisible(account);
  await tester.tap(account);
  await tester.pumpAndSettle();
  final restore = find.text('Restore default settings');
  await tester.ensureVisible(restore);
  await tester.pumpAndSettle();
  await tester.tap(restore);
  await tester.pumpAndSettle();
  expect(find.text('Restore defaults'), findsOneWidget);
  await tester.tap(find.text('Cancel').last);
  await tester.pumpAndSettle();
  expect(preferenceResetCount, 0);
  await tester.ensureVisible(restore);
  await tester.pumpAndSettle();
  await tester.tap(restore);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Restore defaults'));
  await tester.pumpAndSettle();
  expect(preferenceResetCount, 1);
  expect(preferences['theme'], 'SYSTEM');
  expect(preferences['privacy'], {
    'allowRoomInvites': 'EVERYONE',
    'showOnlineStatus': true,
  });
  expect(preferences['notifications']['commentMentions'], true);
  expect(preferences['notifications']['privateMessages'], true);
  expect(preferences['notifications']['messageRequests'], true);
  expect(find.text('Default settings restored.'), findsOneWidget);
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(ListView).last, const Offset(0, -1100));
  await tester.pumpAndSettle();
  final deleteButton = find.text('Delete account').last;
  await tester.ensureVisible(deleteButton);
  await tester.pumpAndSettle();
  await tester.tap(deleteButton);
  await tester.pumpAndSettle();
  expect(
    find.textContaining('This permanently removes your SadaFM profile'),
    findsOneWidget,
  );
  await tester.tap(find.widgetWithText(TextButton, 'Cancel').last);
  await tester.pumpAndSettle();
  expect(accountDeletes, 0);
  await tester.ensureVisible(deleteButton);
  await tester.tap(deleteButton);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Delete account').last);
  await tester.pumpAndSettle();
  expect(accountDeletes, 1);
  expect(find.text('Sign in'), findsOneWidget);
  expect(find.text('Salma'), findsNothing);
}
