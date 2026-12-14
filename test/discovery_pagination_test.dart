import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/data/discovery_api.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/live_discovery_screen.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _room(String id, {String? title}) => {
  'id': id,
  'title': title ?? id,
  'topic': '',
  'hostId': 'host',
  'targetLanguage': 'en',
  'nativeLanguage': 'ar',
  'maxStageSeats': 4,
  'status': 'ACTIVE',
  'createdAt': '2026-12-11T12:00:00Z',
  'speakers': ['host'],
  'participantCount': 1,
  'handRaiseCount': 0,
  'host': {'userId': 'host', 'displayName': 'Host', 'avatarUrl': null},
};

Map<String, dynamic> _page(
  List<Map<String, dynamic>> rooms, {
  required bool hasNext,
}) => {
  'content': rooms,
  'pageable': {'size': 20},
  'cursors': [
    for (final room in rooms)
      {
        'elements': [room['createdAt'], room['id']],
      },
  ],
  'hasNext': hasNext,
};

ApiClient _api(http.Client client) => ApiClient(
  origin: Uri.https('rooms.test'),
  client: client,
  accessToken: () async => 'token',
);

Widget _app(
  ApiClient api,
  LiveDirectoryUpdate update, {
  LiveVoice? voice,
  String? restorationScopeId,
}) => ProviderScope(
  overrides: [
    roomClientProvider.overrideWith((ref) => api),
    liveDirectoryProvider.overrideWith((ref, language) => Stream.value(update)),
    memberProfileProvider.overrideWith(_DiscoveryProfileController.new),
    if (voice != null) liveVoiceProvider.overrideWithValue(voice),
  ],
  child: MaterialApp(
    restorationScopeId: restorationScopeId,
    theme: SadaTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const LiveDiscoveryScreen(),
  ),
);

void main() {
  testWidgets('room search and scroll position survive app restoration', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = _api(
      MockClient((_) async {
        final rooms = [
          for (var index = 0; index < 20; index++)
            _room('room-$index', title: 'French Room $index'),
          _room('english-room', title: 'English Room'),
        ];
        return http.Response(jsonEncode(_page(rooms, hasNext: false)), 200);
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(
      _app(api, const LiveDirectoryUpdate([], {}), restorationScopeId: 'app'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search loaded rooms'));
    await tester.pumpAndSettle();

    final search = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, 'French');
    await tester.pumpAndSettle();
    expect(find.text('English Room'), findsNothing);

    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -900));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(offset, greaterThan(0));

    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(LiveDiscoveryScreen), findsOneWidget);
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(offset, 1),
    );

    await tester.drag(scrollable, const Offset(0, 900));
    await tester.pumpAndSettle();
    final restoredSearch = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(restoredSearch).controller!.text, 'French');
    expect(find.text('English Room'), findsNothing);
  });

  test(
    'room page decodes the service cursor and sends both cursor fields',
    () async {
      final requests = <http.Request>[];
      final api = DiscoveryApi(
        _api(
          MockClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode(_page([_room('room-2')], hasNext: false)),
              200,
            );
          }),
        ),
      );

      final response = await api.rooms(
        language: 'ar',
        size: 2,
        afterCreatedAt: '2026-12-11T12:00:00Z',
        afterId: 'room-1',
      );
      final page = RoomDirectoryPage.fromJson(
        response.data as Map<String, dynamic>,
        requestedSize: 2,
      );

      expect(page.rooms.single.id, 'room-2');
      expect(page.hasNext, isFalse);
      expect(requests.single.url.path, '/api/v1/voice-rooms');
      expect(requests.single.url.queryParameters, {
        'size': '2',
        'afterCreatedAt': '2026-12-11T12:00:00Z',
        'afterId': 'room-1',
        'targetLanguage': 'ar',
        'expand': 'speakers',
      });
      expect(requests.single.headers['authorization'], 'Bearer token');
    },
  );

  test('live count updates include HTTP-only page rows', () {
    final directory = RoomDirectory();
    directory.apply({'type': 'SNAPSHOT', 'rooms': []});

    final update = directory.apply({
      'type': 'ROOM_STATS',
      'roomId': 'paged-room',
      'live': {'participantCount': 9},
    });

    expect(update!.participantCounts['paged-room'], 9);
  });

  testWidgets('active room is excluded from discovery cards', (tester) async {
    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(
            _page([_room('room-1', title: 'Practice room')], hasNext: false),
          ),
          200,
        ),
      ),
    );
    addTearDown(api.client.close);
    final voice = LiveVoice(RoomApi(api))..roomId = 'room-1';
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      _app(api, const LiveDirectoryUpdate([], {}), voice: voice),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('live-discovery-room-room-1')),
      findsNothing,
    );
    expect(find.text('Return to room'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room discovery uses two columns at medium window widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = _api(
      MockClient((_) async {
        return http.Response(
          jsonEncode(
            _page([
              _room('room-1', title: 'Room 1'),
              _room('room-2', title: 'Room 2'),
              _room('room-3', title: 'Room 3'),
            ], hasNext: false),
          ),
          200,
        );
      }),
    );
    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();

    final first = tester.getTopLeft(
      find.byKey(const ValueKey('live-discovery-room-room-1')),
    );
    final second = tester.getTopLeft(
      find.byKey(const ValueKey('live-discovery-room-room-2')),
    );
    final third = tester.getTopLeft(
      find.byKey(const ValueKey('live-discovery-room-room-3')),
    );

    expect(second.dy, closeTo(first.dy, 1));
    expect(second.dx, greaterThan(first.dx));
    expect(third.dy, greaterThan(first.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('discovery retains rooms and retries a failed next page', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 1200);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var pageAttempts = 0;
    final firstPage = [
      for (var index = 1; index <= 20; index++)
        _room('room-$index', title: 'Room $index'),
    ];
    final api = _api(
      MockClient((request) async {
        if (request.url.queryParameters['afterId'] == null) {
          return http.Response(
            jsonEncode(_page(firstPage, hasNext: true)),
            200,
          );
        }
        pageAttempts++;
        expect(request.url.queryParameters['afterId'], 'room-20');
        if (pageAttempts == 1) return http.Response('', 503);
        return http.Response(
          jsonEncode(
            _page([_room('room-21', title: 'Room 21')], hasNext: false),
          ),
          200,
        );
      }),
    );
    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('live-discovery-room-room-1')),
      findsOneWidget,
    );
    final firstRoom = tester.getTopLeft(
      find.byKey(const ValueKey('live-discovery-room-room-1')),
    );
    final secondRoom = tester.getTopLeft(
      find.byKey(const ValueKey('live-discovery-room-room-2')),
    );
    expect(secondRoom.dx, closeTo(firstRoom.dx, 1));
    expect(secondRoom.dy, greaterThan(firstRoom.dy));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -7000));
    await tester.pumpAndSettle();
    final loadMore = find.text('Load more rooms');
    expect(loadMore, findsOneWidget);
    await tester.tap(loadMore);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -7000));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 7000));
    await tester.pumpAndSettle();
    expect(find.text('Room 1'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -7000));
    await tester.pumpAndSettle();

    final retry = find.text('Try again');
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(pageAttempts, 2);
    expect(find.text('Room 21'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 7000));
    await tester.pumpAndSettle();
    expect(find.text('Room 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('realtime room closure removes an HTTP page row', (tester) async {
    final api = _api(
      MockClient((request) async {
        return http.Response(
          jsonEncode(
            _page([_room('room-1', title: 'Closed room')], hasNext: false),
          ),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      _app(api, const LiveDirectoryUpdate([], {'room-1'})),
    );
    await tester.pumpAndSettle();

    expect(find.text('Closed room'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room creation stays in flow at 320 dp and large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = _api(
      MockClient((_) async {
        return http.Response(
          jsonEncode(_page([_room('room-1')], hasNext: false)),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          roomClientProvider.overrideWith((ref) => api),
          liveDirectoryProvider.overrideWith(
            (ref, language) => Stream.value(const LiveDirectoryUpdate([], {})),
          ),
          memberProfileProvider.overrideWith(_DiscoveryProfileController.new),
        ],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.7)),
            child: child!,
          ),
          home: const LiveDiscoveryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Start a room'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.ensureVisible(find.text('Start a room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a room'));
    await tester.pumpAndSettle();

    final titleField = tester.widget<TextField>(find.byType(TextField));
    expect(titleField.controller!.text, isNotEmpty);
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byType(DropdownButtonFormField<String>),
          )
          .initialValue,
      'fr',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('rooms reflow in Arabic RTL with large text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = _api(
      MockClient(
        (_) async => http.Response(jsonEncode(_page([], hasNext: false)), 200),
      ),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          roomClientProvider.overrideWith((ref) => api),
          liveDirectoryProvider.overrideWith(
            (ref, language) => Stream.value(const LiveDirectoryUpdate([], {})),
          ),
          memberProfileProvider.overrideWith(_DiscoveryProfileController.new),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.7)),
            child: child!,
          ),
          home: const LiveDiscoveryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('محادثة اليوم'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('المزيد'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('المزيد'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('language changes reset the cursor and filter REST results', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        if (request.url.queryParameters.containsKey('afterId')) {
          return http.Response(
            jsonEncode(_page([_room('room-2')], hasNext: false)),
            200,
          );
        }
        return http.Response(
          jsonEncode(_page([_room('room-1')], hasNext: true)),
          200,
        );
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    expect(requests.first.url.queryParameters['targetLanguage'], 'fr');

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load more rooms'));
    await tester.pumpAndSettle();
    expect(requests[1].url.queryParameters['afterId'], 'room-1');

    await tester.tap(find.byTooltip('More languages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(requests.last.url.queryParameters['targetLanguage'], 'en');
    expect(requests.last.url.queryParameters, isNot(contains('afterId')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty language feed can broaden to all rooms', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(_page([], hasNext: false)), 200);
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    expect(requests.first.url.queryParameters['targetLanguage'], 'fr');
    expect(find.text('No French rooms right now'), findsOneWidget);
    expect(find.text('All languages').last, findsOneWidget);

    await tester.tap(find.text('All languages').last);
    await tester.pumpAndSettle();

    expect(
      requests.last.url.queryParameters,
      isNot(contains('targetLanguage')),
    );
    expect(tester.takeException(), isNull);
  });
}

class _DiscoveryProfileController extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('me', 'Me', 'me', 'ar', ['fr'], '', null);
}
