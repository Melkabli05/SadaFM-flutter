import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/live_discovery_screen.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/live_room_screen.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_in_room_banner.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _Member extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async => const MemberProfile(
    'listener',
    'Listener',
    'listener',
    'en',
    ['fr'],
    '',
    null,
  );
}

class _Preferences extends AccountPreferenceController {
  @override
  Future<AccountPreferences> build() async =>
      AccountPreferences.fromJson({'uiLanguage': 'en', 'theme': 'LIGHT'}, null);
}

/// Substitute only the native audio transport; exercise the room API wrapper.
class _TestVoice extends LiveVoice {
  _TestVoice(super.api);

  @override
  bool get connected => roomId != null;

  @override
  Future<void> connect(String id) async {
    await api.join(id);
    roomId = id;
    await refresh();
  }
}

void main() {
  _registerWalkthrough(hostScenario: false);
  _registerWalkthrough(hostScenario: true);
}

void _registerWalkthrough({required bool hostScenario}) {
  testWidgets(
    hostScenario
        ? 'solo host can open settings and end the room only after confirming'
        : 'listener joins from Rooms, replies, minimizes, returns and leaves',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const title = 'French coffee break';
      const original = 'What do you order at a café?';
      const reply = 'A coffee and a croissant.';
      final room = <String, dynamic>{
        'id': 'coffee-room',
        'title': title,
        'targetLanguage': 'fr',
        'nativeLanguage': 'en',
        'topic': 'Daily life',
        'maxStageSeats': 8,
        'status': 'ACTIVE',
        'createdAt': '2026-12-21T10:00:00Z',
        'hostId': hostScenario ? 'listener' : 'host',
        'host': {
          'userId': hostScenario ? 'listener' : 'host',
          'displayName': hostScenario ? 'Listener' : 'Nora',
        },
        'participantCount': hostScenario ? 1 : 2,
        'handRaiseCount': 0,
      };
      final comments = <Map<String, dynamic>>[
        if (!hostScenario)
          {
            'id': 'original',
            'authorId': 'host',
            'type': 'TEXT',
            'content': original,
          },
      ];
      final writes = <String>[];
      Map<String, dynamic>? sentReply;
      var rejectLeave = true;
      final viewerRole = hostScenario ? 'HOST' : 'LISTENER';
      var closeAttempts = 0;
      String? selectedReaction;
      final transport = MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'DELETE' && path.endsWith('/coffee-room')) {
          closeAttempts++;
          return http.Response('', 204);
        }
        if (request.method == 'POST') {
          writes.add(path);
          if (path.endsWith('/comments')) {
            sentReply = jsonDecode(request.body) as Map<String, dynamic>;
            comments.add({
              'id': 'reply',
              'authorId': 'listener',
              'type': 'TEXT',
              'content': reply,
              'replyTo': 'original',
            });
          }
          if (path.endsWith('/reactions')) {
            selectedReaction =
                (jsonDecode(request.body) as Map)['reaction'] as String;
          }
          if (path.endsWith('/leave') && rejectLeave) {
            return http.Response('', 503);
          }
          return http.Response('', 204);
        }
        if (path.endsWith('/participants/snapshot')) {
          return http.Response(
            jsonEncode({
              'role': viewerRole,
              'room': room,
              'snapshot': {
                'speakers': [
                  if (viewerRole == 'HOST')
                    {'userId': 'listener', 'displayName': 'Listener'}
                  else
                    {'userId': 'host', 'displayName': 'Nora'},
                ],
                'audienceCount': hostScenario ? 0 : 1,
                'audience': {'audiencePreview': [], 'hasMoreAudience': false},
                'moderators': [],
                'hostMuted': [],
                'pendingInvites': [],
                'handRaiseQueue': [],
                'handRaiseProfiles': [],
                'chat': {
                  'comments': comments,
                  'muted': false,
                  'mutedUsers': [],
                  'reactions': [],
                },
                'engagement': {},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/voice-rooms')) {
          return http.Response(
            jsonEncode({
              'content': [room],
              'cursors': [],
              'hasNext': false,
            }),
            200,
          );
        }
        if (path.endsWith('/coffee-room')) {
          return http.Response(jsonEncode(room), 200);
        }
        return http.Response('{}', 404);
      });
      addTearDown(transport.close);
      final api = ApiClient(
        origin: Uri.https('rooms.test'),
        client: transport,
        accessToken: () async => 'token',
      );
      final voice = _TestVoice(RoomApi(api));
      addTearDown(voice.dispose);
      final router = GoRouter(
        initialLocation: '/rooms',
        routes: [
          GoRoute(
            path: '/rooms',
            builder: (_, _) => Scaffold(
              body: const LiveDiscoveryScreen(),
              bottomNavigationBar: LiveInRoomBanner(
                voice: voice,
                path: '/rooms',
              ),
            ),
          ),
          GoRoute(
            path: '/room/:id',
            builder: (_, state) => LiveRoomScreen(state.pathParameters['id']!),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roomClientProvider.overrideWithValue(api),
            userClientProvider.overrideWithValue(api),
            liveVoiceProvider.overrideWithValue(voice),
            memberProfileProvider.overrideWith(_Member.new),
            accountPreferencesProvider.overrideWith(_Preferences.new),
            configurationProvider.overrideWithValue(
              const MobileConfiguration(
                '',
                '',
                '',
                'https://users.test',
                'https://rooms.test',
              ),
            ),
            liveDirectoryProvider.overrideWith(
              (_, _) => Stream.value(
                LiveDirectoryUpdate([ListedRoom.fromJson(room)], {}),
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: SadaTheme.light,
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final join = find.text('Join room').first;
      await tester.ensureVisible(join);
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(find.byType(LiveRoomScreen), findsOneWidget);
      expect(voice.joined?.role, viewerRole, reason: '${voice.error}');
      if (hostScenario) {
        final menu = find.byKey(const ValueKey('room-header-host-menu'));
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Room settings'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('room-settings-save')),
          findsOneWidget,
        );
        expect(find.text('End room for everyone'), findsNothing);
        router.pop();
        await tester.pumpAndSettle();
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('End room for everyone'));
        await tester.pumpAndSettle();
        expect(find.text('End this room?'), findsOneWidget);
        expect(closeAttempts, 0);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(voice.connected, isTrue);
        expect(closeAttempts, 0);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('End room for everyone'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'End room'));
        await tester.pumpAndSettle();
        expect(closeAttempts, 1);
        expect(voice.connected, isFalse);
        expect(tester.takeException(), isNull);
        return;
      }
      expect(voice.micOn, isFalse);
      expect(find.byTooltip('Raise hand'), findsOneWidget);
      await tester.longPress(find.textContaining(original, findRichText: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      final field = find.byKey(
        const ValueKey('room-comment-composer-coffee-room'),
      );
      await tester.enterText(field, reply);
      tester.view.viewInsets = const FakeViewPadding(bottom: 285);
      await tester.pumpAndSettle();
      final send = find.byKey(const ValueKey('room-send-comment'));
      expect(tester.getBottomRight(send).dy, lessThanOrEqualTo(559));
      final shortcut = find.byKey(const ValueKey('room-reaction-shortcut'));
      final strip = find.byKey(const ValueKey('room-reaction-strip'));
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
      expect(strip, findsOneWidget);
      expect(
        tester.getBottomRight(strip).dy,
        lessThan(tester.getTopLeft(field).dy),
      );
      final focus = tester.widget<TextField>(field).focusNode!;
      expect(focus.hasFocus, isTrue);
      // Exercise the route-level fallback when Back reaches Flutter while the
      // IME is still up. Showing reactions must not take precedence.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(strip, findsOneWidget);
      expect(voice.draft, reply);
      expect(voice.draftReplyTo?.id, 'original');
      expect(voice.roomId, 'coffee-room');
      expect(voice.connected, isTrue);
      expect(writes.where((path) => path.endsWith('/leave')), isEmpty);
      expect(find.byType(LiveRoomScreen), findsOneWidget);
      await tester.enterText(field, reply);
      await tester.tap(find.byKey(const ValueKey('room-reaction-CLAP')));
      await tester.pumpAndSettle();
      expect(selectedReaction, 'CLAP');
      expect(strip, findsNothing);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(find.byKey(const ValueKey('room-header-host-menu')), findsNothing);
      await tester.tapAt(const Offset(2, 140));
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(voice.draft, reply);
      await tester.tap(find.byTooltip('Minimize room'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/rooms');
      expect(voice.connected, isTrue);
      expect(writes.where((path) => path.endsWith('/leave')), isEmpty);
      await tester.tap(find.byKey(const ValueKey('mini-room-return')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, reply);
      expect(voice.draftReplyTo?.id, 'original');
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(sentReply?['replyTo'], 'original');
      expect(sentReply?['content'], reply);
      expect(voice.draft, '');
      expect(voice.joined!.messages.last.content, reply);
      Future<void> leaveRoom() async {
        final menu = find.byKey(const ValueKey('room-header-guest-menu'));
        expect(menu, findsOneWidget);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        expect(find.text('Room settings'), findsNothing);
        expect(find.text('End room for everyone'), findsNothing);
        await tester.tap(find.text('Leave room'));
        await tester.pumpAndSettle();
      }

      await leaveRoom();
      expect(find.byType(LiveRoomScreen), findsOneWidget);
      expect(voice.connected, isTrue);
      rejectLeave = false;
      await leaveRoom();
      expect(router.routeInformationProvider.value.uri.path, '/rooms');
      expect(find.byType(LiveRoomScreen), findsNothing);
      expect(voice.roomId, isNull);
      expect(find.byKey(const ValueKey('mini-room-return')), findsNothing);
      expect(writes.map((path) => path.split('/').last), [
        'join',
        'reactions',
        'comments',
        'leave',
        'leave',
      ]);
      expect(tester.takeException(), isNull);
    },
  );
}
