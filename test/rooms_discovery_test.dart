import 'dart:async';
import 'dart:convert';

import 'package:flutter/rendering.dart' show ScrollDirection;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/data/discovery_api.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/live_discovery_screen.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/daily_conversation_card.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';
import 'package:sadafm_mobile/features/profile/models/daily_discovery.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _room(
  String id, {
  String? title,
  String language = 'en',
}) => {
  'id': id,
  'title': title ?? id,
  'topic': 'Practice together',
  'hostId': 'host',
  'targetLanguage': language,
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
  bool hasNext = false,
  int size = 20,
}) => {
  'content': rooms,
  'pageable': {'size': size},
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
  ApiClient? preferenceApi,
  String? restorationScopeId,
  Locale? locale,
  ThemeData? theme,
  double? textScale,
  Stream<LiveDirectoryUpdate> Function(String?)? directoryStream,
}) => ProviderScope(
  overrides: [
    roomClientProvider.overrideWith((ref) => api),
    if (preferenceApi != null)
      userClientProvider.overrideWithValue(preferenceApi)
    else
      accountPreferencesProvider.overrideWith(_LegacyPreferences.new),
    liveDirectoryProvider.overrideWith(
      (ref, language) =>
          directoryStream?.call(language) ?? Stream.value(update),
    ),
    memberProfileProvider.overrideWith(_DiscoveryProfileController.new),
    if (voice != null) liveVoiceProvider.overrideWithValue(voice),
  ],
  child: MaterialApp(
    restorationScopeId: restorationScopeId,
    locale: locale,
    theme: theme ?? SadaTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: textScale == null
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
    home: const LiveDiscoveryScreen(),
  ),
);

class _LegacyPreferences extends AccountPreferenceController {
  @override
  Future<AccountPreferences> build() async =>
      AccountPreferences.fromJson({'theme': 'LIGHT', 'uiLanguage': 'en'}, null);
}

void main() {
  testWidgets('language filters use native single-select choices', (
    tester,
  ) async {
    String? selected;
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => DiscoveryLanguageFilters(
                languages: const ['en', 'fr'],
                selectedLanguage: selected,
                onSelected: (value) => setState(() => selected = value),
                onMore: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final french = find.widgetWithText(ChoiceChip, 'French');
      final all = find.widgetWithText(ChoiceChip, 'All');
      expect(tester.widget<ChoiceChip>(all).selected, isTrue);
      expect(tester.widget<ChoiceChip>(french).selected, isFalse);
      await tester.tap(french);
      await tester.pumpAndSettle();
      expect(selected, 'fr');
      expect(tester.widget<ChoiceChip>(french).selected, isTrue);
      expect(tester.widget<ChoiceChip>(french).showCheckmark, isTrue);
      expect(tester.widget<ChoiceChip>(all).selected, isFalse);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'rooms stays accessible at 320 dp in Arabic dark mode at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _api(
        MockClient(
          (_) async => http.Response(
            jsonEncode(_page([_room('room-1', title: 'محادثة جديدة')])),
            200,
          ),
        ),
      );
      addTearDown(api.client.close);

      await tester.pumpWidget(
        _app(
          api,
          const LiveDirectoryUpdate([], {}),
          locale: const Locale('ar'),
          theme: SadaTheme.highContrastDark,
          textScale: 2,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        Directionality.of(tester.element(find.byType(LiveDiscoveryScreen))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('signed-in discovery opens room setup from the FAB', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api(
      MockClient((_) async => http.Response(jsonEncode(_page([])), 200)),
    );
    addTearDown(api.client.close);
    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    final fab = find.byType(FloatingActionButton);
    final list = find.byType(CustomScrollView);
    expect(fab, findsOneWidget);
    expect(tester.getRect(fab).center.dx, greaterThan(195));
    expect(
      tester.getRect(list).bottom,
      greaterThan(tester.getRect(fab).bottom),
    );
    await tester.tap(fab);
    await tester.pumpAndSettle();
    expect(find.text('Open room'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rooms grid switches at 600 dp of available content width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(_page([_room('room-1'), _room('room-2')])),
          200,
        ),
      ),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();

    final first = find.byKey(const ValueKey('live-discovery-room-room-1'));
    final second = find.byKey(const ValueKey('live-discovery-room-room-2'));
    expect(
      tester.getTopLeft(first).dy,
      closeTo(tester.getTopLeft(second).dy, 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('rooms page follows the server feed and language preference', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(
            _page([
              _room('english-room', title: 'English room'),
              _room('french-room', title: 'French room', language: 'fr'),
            ]),
          ),
          200,
        );
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();

    expect(requests, hasLength(1));
    expect(requests.single.url.queryParameters['size'], '20');
    expect(requests.single.url.queryParameters['targetLanguage'], 'fr');
    expect(find.text('For you'), findsWidgets);
    expect(find.byType(DailyConversationCard), findsNothing);
    expect(find.text('French room'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('English room'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('English room'), findsOneWidget);
    expect(find.text('Load more rooms'), findsNothing);
    expect(find.byType(SliverAppBar), findsNothing);
    expect(find.byTooltip('Search loaded rooms'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search filters loaded rooms without a directory request', (
    tester,
  ) async {
    var requests = 0;
    final api = _api(
      MockClient((_) async {
        requests++;
        return http.Response(
          jsonEncode(
            _page([
              _room('coffee', title: 'French over coffee', language: 'fr'),
              _room('music', title: 'French music', language: 'fr'),
            ]),
          ),
          200,
        );
      }),
    );
    addTearDown(api.client.close);
    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search loaded rooms'));
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('rooms-loaded-search'));
    expect(tester.widget(bar), isA<SearchBar>());
    final search = find.descendant(of: bar, matching: find.byType(TextField));
    await tester.enterText(search, 'COFFEE');
    await tester.pumpAndSettle();
    expect(find.text('French over coffee'), findsOneWidget);
    expect(find.text('French music'), findsNothing);
    expect(requests, 1);

    await tester.enterText(search, 'no-such-room');
    await tester.pumpAndSettle();
    expect(find.text('No matching loaded rooms'), findsOneWidget);
    expect(requests, 1);
    await tester.tap(find.widgetWithText(FilledButton, 'Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('French music'), findsOneWidget);
    expect(requests, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room mode keeps selection through a system text-size change', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(
            _page([
              _room('preferred', title: 'French room', language: 'fr'),
              _room('other', title: 'English room'),
            ]),
          ),
          200,
        ),
      ),
    );
    addTearDown(api.client.close);
    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    final mode = find.byType(SegmentedButton<bool>);
    expect(
      tester.widget<SegmentedButton<bool>>(mode).direction,
      Axis.horizontal,
    );
    await tester.tap(find.descendant(of: mode, matching: find.text('For you')));
    await tester.pumpAndSettle();
    expect(tester.widget<SegmentedButton<bool>>(mode).selected, {true});
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    expect(tester.widget<SegmentedButton<bool>>(mode).direction, Axis.vertical);
    expect(tester.widget<SegmentedButton<bool>>(mode).selected, {true});
    expect(tester.takeException(), isNull);
  });

  testWidgets('For you shows only explicitly preferred languages', (
    tester,
  ) async {
    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(
            _page([
              _room('preferred', title: 'French for beginners', language: 'fr'),
              _room('other', title: 'English for beginners'),
            ]),
          ),
          200,
        ),
      ),
    );
    addTearDown(api.client.close);
    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<bool>),
        matching: find.text('For you'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('French for beginners'), findsOneWidget);
    expect(find.text('English for beginners'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<bool>),
        matching: find.text('All rooms'),
      ),
    );
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('English for beginners'),
      180,
      scrollable: scrollable,
    );
    expect(find.text('English for beginners'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ended cards cannot join and structural changes wait for scroll idle',
    (tester) async {
      final events = StreamController<LiveDirectoryUpdate>.broadcast();
      addTearDown(events.close);
      final api = _api(
        MockClient(
          (_) async => http.Response(
            jsonEncode(
              _page([
                _room('existing', title: 'Original room', language: 'fr'),
              ]),
            ),
            200,
          ),
        ),
      );
      addTearDown(api.client.close);
      await tester.pumpWidget(
        _app(
          api,
          const LiveDirectoryUpdate([], {}),
          directoryStream: (language) => language == null
              ? events.stream
              : Stream.value(const LiveDirectoryUpdate([], {})),
        ),
      );
      await tester.pumpAndSettle();
      events.add(const LiveDirectoryUpdate([], {}));
      await tester.pumpAndSettle();
      final original = find.byKey(
        const ValueKey('live-discovery-room-existing'),
      );
      expect(original, findsOneWidget);
      final scrollable = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      final state = tester.state<ScrollableState>(scrollable);
      void notify(ScrollDirection direction) => UserScrollNotification(
        metrics: state.position,
        context: state.context,
        direction: direction,
      ).dispatch(state.context);

      notify(ScrollDirection.reverse);
      events.add(
        const LiveDirectoryUpdate(
          [ListedRoom('new', 'New room', '', 'fr', 'Host', 2)],
          {'existing'},
        ),
      );
      await tester.pumpAndSettle();

      expect(original, findsOneWidget);
      expect(find.text('Room ended'), findsOneWidget);
      final join = find.descendant(
        of: original,
        matching: find.widgetWithText(FilledButton, 'Try again'),
      );
      expect(join, findsNothing);
      expect(
        find.descendant(
          of: original,
          matching: find.widgetWithText(FilledButton, 'Join room'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('live-discovery-room-new')),
        findsNothing,
      );

      notify(ScrollDirection.idle);
      await tester.pumpAndSettle();
      expect(original, findsNothing);
      expect(
        find.byKey(const ValueKey('live-discovery-room-new')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('rooms load the next cursor page as the feed nears its end', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        if (request.url.queryParameters.containsKey('afterId')) {
          return http.Response(
            jsonEncode(_page([_room('room-12'), _room('room-13')])),
            200,
          );
        }
        return http.Response(
          jsonEncode(
            _page([
              for (var index = 0; index < 12; index++)
                _room('room-$index', title: 'Room $index'),
            ], hasNext: true),
          ),
          200,
        );
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(requests.first.url.queryParameters['size'], '20');

    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Room 11'),
      360,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
    expect(requests.last.url.queryParameters['afterId'], 'room-11');
    expect(
      requests.last.url.queryParameters['afterCreatedAt'],
      '2026-12-11T12:00:00Z',
    );
    expect(find.text('room-12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed room page keeps results and retries the same cursor', (
    tester,
  ) async {
    final requests = <http.Request>[];
    var pageAttempts = 0;
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        if (!request.url.queryParameters.containsKey('afterId')) {
          return http.Response(
            jsonEncode(
              _page([
                for (var index = 0; index < 12; index++)
                  _room('room-$index', title: 'Room $index'),
              ], hasNext: true),
            ),
            200,
          );
        }
        pageAttempts++;
        if (pageAttempts == 1) return http.Response('', 503);
        return http.Response(jsonEncode(_page([_room('room-12')])), 200);
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Room 11'),
      360,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
    expect(find.text('Room 11'), findsOneWidget);
    expect(
      find.text('Couldn’t complete that request. Try again.'),
      findsOneWidget,
    );
    final retry = find.text('Try again').last;
    await tester.scrollUntilVisible(
      retry.hitTestable(),
      160,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(retry.hitTestable());
    await tester.pumpAndSettle();

    expect(requests, hasLength(3));
    expect(requests.last.url.queryParameters['afterId'], 'room-11');
    expect(find.text('Room 11'), findsOneWidget);
    expect(find.text('room-12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('conversation prompt rotates only after a manual request', (
    tester,
  ) async {
    final api = _api(
      MockClient((_) async => http.Response(jsonEncode(_page([])), 200)),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();

    final banner = find.byType(DailyConversationCard);
    final directory = find.text('Happening now');
    expect(directory, findsOneWidget);
    expect(
      tester.getBottomLeft(banner).dy,
      lessThan(tester.getTopLeft(directory).dy),
    );
    final before = tester
        .widgetList<Text>(
          find.descendant(of: banner, matching: find.byType(Text)),
        )
        .map((text) => text.data)
        .toList();
    final start = find.widgetWithText(FilledButton, 'Start a room');
    final another = find.byKey(const ValueKey('rooms-banner-another-idea'));
    expect(find.text('Another idea'), findsOneWidget);
    expect(
      tester.getCenter(start).dy,
      closeTo(tester.getCenter(another).dy, 1),
    );
    expect(tester.getSize(another).height, greaterThanOrEqualTo(48));
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester
          .widgetList<Text>(
            find.descendant(of: banner, matching: find.byType(Text)),
          )
          .map((text) => text.data),
      orderedEquals(before),
    );
    await tester.tap(another);
    await tester.pumpAndSettle();
    final after = tester
        .widgetList<Text>(
          find.descendant(of: banner, matching: find.byType(Text)),
        )
        .map((text) => text.data)
        .toList();

    expect(after, isNot(before));
    expect(banner, findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byTooltip('Dismiss'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('language and scroll state survive app restoration', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final requests = <http.Request>[];
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(
            _page([
              for (var index = 0; index < 12; index++)
                _room(
                  'room-$index',
                  title: 'French room $index',
                  language: 'fr',
                ),
            ]),
          ),
          200,
        );
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(
      _app(api, const LiveDirectoryUpdate([], {}), restorationScopeId: 'app'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More languages'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('language-picker-bottom-sheet')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('language-picker-search')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'en',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-option-en')));
    await tester.pumpAndSettle();
    expect(requests.last.url.queryParameters['targetLanguage'], 'en');

    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -500));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(offset, greaterThan(0));

    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(offset, 1),
    );
    expect(requests.last.url.queryParameters['targetLanguage'], 'en');
    expect(tester.takeException(), isNull);
  });

  test(
    'room API retains its paired cursor contract for supported callers',
    () async {
      final requests = <http.Request>[];
      final api = DiscoveryApi(
        _api(
          MockClient((request) async {
            requests.add(request);
            return http.Response(jsonEncode(_page([_room('room-2')])), 200);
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

  test('live count updates include HTTP-only room rows', () {
    final directory = RoomDirectory();
    directory.apply({'type': 'SNAPSHOT', 'rooms': []});

    final update = directory.apply({
      'type': 'ROOM_STATS',
      'roomId': 'http-room',
      'live': {'participantCount': 9},
    });

    expect(update!.participantCounts['http-room'], 9);
  });

  test('daily discovery accepts matching, current room creation actions', () {
    final date = DateTime(2026, 12, 15);
    final discovery = DailyDiscovery.tryParse({
      'localDate': '2026-12-15',
      'dailyKind': 'language',
      'byLanguage': {
        'fr': {
          'expression': {
            'type': 'EXPRESSION',
            'category': 'friendship',
            'language': 'fr',
            'title': 'Briser la glace',
            'description': 'Mettre quelqu’un à l’aise.',
            'descriptionLanguage': 'fr',
            'action': {
              'type': 'CREATE_ROOM',
              'payload': {
                'language': 'fr',
                'title': 'Comment briser la glace ?',
              },
            },
          },
        },
        'en': {
          'expression': {
            'type': 'EXPRESSION',
            'language': 'en',
            'title': 'Break the ice',
            'action': {
              'type': 'CREATE_ROOM',
              'payload': {'language': 'ar', 'title': 'Wrong language'},
            },
          },
        },
      },
    })!;
    final card = discovery.forLanguage('fr', date)!;
    expect(card.kind, DailyDiscoveryCardKind.expression);
    expect(card.title, 'Briser la glace');
    expect(card.creationTitle, 'Comment briser la glace ?');
    expect(discovery.forLanguage('en', date), isNull);
    expect(discovery.forLanguage('fr', DateTime(2026, 12, 16)), isNull);
  });

  test('directory decodes engagement snapshots and rejects stale changes', () {
    final directory = RoomDirectory();
    Map<String, dynamic> summary(
      int revision, {
      String? activity,
      bool pollOpen = false,
      int? pollEndsAt,
    }) => {
      'revision': revision,
      'activity': activity,
      'pollOpen': pollOpen,
      'pollEndsAt': pollEndsAt,
    };
    LiveDirectoryUpdate? apply(String id, Map<String, dynamic> engagement) =>
        directory.apply({
          'type': 'ROOM_ENGAGEMENT',
          'roomId': id,
          'engagement': engagement,
        });
    final room = _room('known')
      ..['engagement'] = summary(2, activity: 'HOT_SEAT');
    final page = RoomDirectoryPage.fromJson(_page([room]));
    expect(page.rooms.single.engagement?.activity, 'HOT_SEAT');
    final snapshot = directory.apply({
      'type': 'SNAPSHOT',
      'rooms': [room, _room('second')],
    });
    expect(snapshot!.rooms.first.engagement?.revision, 2);
    expect(apply('unknown', summary(3, activity: 'QUIZ_ROUND')), isNull);
    expect(apply('known', summary(1)), isNull);
    expect(apply('known', summary(2)), isNull);

    final started = apply(
      'known',
      summary(4, activity: 'QUIZ_ROUND', pollOpen: true, pollEndsAt: 100),
    )!;
    expect(started.rooms.map((room) => room.id), ['known', 'second']);
    expect(started.rooms.first.engagement?.activity, 'QUIZ_ROUND');
    expect(started.rooms.first.engagement?.hasOpenPoll(99), isTrue);
    expect(started.rooms.first.engagement?.hasOpenPoll(100), isFalse);

    final stats = directory.apply({
      'type': 'ROOM_STATS',
      'roomId': 'known',
      'live': {'participantCount': 7},
    })!;
    expect(stats.rooms.first.count, 7);
    expect(stats.rooms.first.engagement?.activity, 'QUIZ_ROUND');

    final staleRoom = directory.apply({'type': 'ROOM_UPDATED', 'room': room})!;
    expect(staleRoom.rooms.first.engagement?.activity, 'QUIZ_ROUND');

    final ended = apply('known', summary(5))!;
    expect(ended.rooms.first.engagement?.activity, isNull);
    expect(ended.rooms.first.engagement?.pollOpen, isFalse);
    expect(apply('known', summary(4, activity: 'QUIZ_ROUND')), isNull);
    directory.apply({'type': 'ROOM_CLOSED', 'roomId': 'known'});
    expect(apply('known', summary(6, activity: 'HOT_SEAT')), isNull);
  });

  testWidgets('discovery card updates engagement in place from the room feed', (
    tester,
  ) async {
    final events = StreamController<LiveDirectoryUpdate>.broadcast();
    addTearDown(events.close);
    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(
            _page([_room('room', title: 'Practice room', language: 'fr')]),
          ),
          200,
        ),
      ),
    );
    addTearDown(api.client.close);
    final directory = RoomDirectory();
    await tester.pumpWidget(
      _app(
        api,
        const LiveDirectoryUpdate([], {}),
        directoryStream: (_) => events.stream,
      ),
    );
    events.add(
      directory.apply({
        'type': 'SNAPSHOT',
        'rooms': [_room('room', title: 'Practice room', language: 'fr')],
      })!,
    );
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('live-discovery-room-room'));
    final element = tester.element(card);
    expect(find.text('Quick quiz'), findsNothing);

    void publish(int revision, String? activity) => events.add(
      directory.apply({
        'type': 'ROOM_ENGAGEMENT',
        'roomId': 'room',
        'engagement': {
          'revision': revision,
          'activity': activity,
          'pollOpen': true,
          'pollEndsAt': 100,
        },
      })!,
    );

    publish(1, 'QUIZ_ROUND');
    await tester.pumpAndSettle();
    expect(tester.element(card), same(element));
    expect(
      find.descendant(of: card, matching: find.text('Quick quiz')),
      findsOneWidget,
    );
    expect(find.text('Poll'), findsNothing);

    publish(2, null);
    await tester.pumpAndSettle();
    expect(tester.element(card), same(element));
    expect(find.text('Quick quiz'), findsNothing);
  });

  testWidgets('the active room stays in the list with a return action', (
    tester,
  ) async {
    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(_page([_room('room-1', language: 'fr')])),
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
      findsOneWidget,
    );
    expect(find.text('Return to room'), findsOneWidget);
    expect(find.text('Today\'s conversation · French'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room card waits for confirmed membership before motion', (
    tester,
  ) async {
    var current = false;
    var confirmed = false;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              update = setState;
              return RoomDiscoveryCard(
                room: const ListedRoom(
                  'room-1',
                  'English practice',
                  '',
                  'en',
                  'Chadia',
                  8,
                  null,
                  [],
                ),
                imageOrigin: Uri.https('users.test'),
                currentRoom: current,
                membershipConfirmed: confirmed,
                availabilityUnknown: false,
                joining: false,
                pinned: false,
                onAction: () {},
              );
            },
          ),
        ),
      ),
    );
    final cue = find.descendant(
      of: find.byType(SadaStateArrival),
      matching: find.byType(CustomPaint),
    );
    update(() => current = true);
    await tester.pump();
    expect(cue, findsNothing);
    update(() => confirmed = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    expect(cue, findsOneWidget);
    expect(find.text('In this room'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(cue, findsNothing);
  });

  testWidgets('room cards expose direct join and reversible options', (
    tester,
  ) async {
    var actions = 0;
    var pins = 0;
    var hides = 0;
    String? openedProfile;

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RoomDiscoveryCard(
            room: const ListedRoom(
              'room-1',
              'A room to join',
              '',
              'en',
              'Camille',
              3,
              null,
              [RoomSpeakerPreview('speaker', 'Nora', null)],
              'host',
            ),
            imageOrigin: Uri.https('users.test'),
            currentRoom: false,
            availabilityUnknown: false,
            joining: false,
            pinned: false,
            onAction: () => actions++,
            onTogglePin: () => pins++,
            onHide: () => hides++,
            onOpenProfile: (id) => openedProfile = id,
          ),
        ),
      ),
    );

    expect(find.text('Live'), findsNothing);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Join A room to join'), findsOneWidget);
    semantics.dispose();
    expect(find.text('Nora'), findsNothing);
    final action = find.widgetWithText(FilledButton, 'Join room');
    final host = find.text('Camille');
    final hostDetails = find.text('Host');
    expect(hostDetails, findsOneWidget);
    expect(
      tester.getCenter(action).dy,
      inInclusiveRange(
        tester.getTopLeft(host).dy,
        tester.getBottomLeft(hostDetails).dy,
      ),
    );
    await tester.tap(find.byTooltip('Hosted by Camille'));
    expect(openedProfile, 'host');
    await tester.tap(find.byTooltip('Nora'));
    expect(openedProfile, 'speaker');
    openedProfile = null;
    await tester.tap(find.text('A room to join'));
    await tester.pumpAndSettle();
    expect(actions, 0);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(actions, 1);

    await tester.tap(find.byTooltip('Room options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Host and speakers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nora'));
    await tester.pumpAndSettle();
    expect(openedProfile, 'speaker');

    await tester.tap(find.byTooltip('Room options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin room'));
    await tester.pumpAndSettle();
    expect(pins, 1);

    await tester.tap(find.byTooltip('Room options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not interested'));
    await tester.pumpAndSettle();
    expect(hides, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room cards lead with the title and stack at 320 dp in RTL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const room = ListedRoom(
      'arabic-room',
      'نتحدث اليوم عن السفر واللغات وتجاربنا اليومية',
      'نتبادل الأفكار عن تعلم اللغات وعن تجارب السفر مع الأصدقاء',
      'ar',
      'سارة بن عبد الرحمن',
      24,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SadaTheme.highContrastDark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.lg),
            child: RoomDiscoveryCard(
              room: room,
              imageOrigin: Uri.https('users.test'),
              currentRoom: false,
              availabilityUnknown: true,
              joining: false,
              pinned: false,
              onAction: () {},
              onTogglePin: () {},
              onHide: () {},
              onOpenProfile: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byType(RoomDiscoveryCard);
    final locale = AppLocalizations.of(tester.element(card))!;
    final title = find.text(room.title);
    final attendance = find.text(locale.roomAttendance(room.count));
    final host = find.text(locale.roomHostedBy(room.host!));
    final action = find.widgetWithText(FilledButton, locale.tryAgain);

    expect(Directionality.of(tester.element(card)), TextDirection.rtl);
    expect(
      tester.getTopLeft(title).dy,
      lessThan(tester.getTopLeft(attendance).dy),
    );
    expect(
      tester.getTopLeft(action).dy,
      greaterThan(tester.getBottomLeft(host).dy),
    );
    expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
    expect(tester.widget<Text>(title).maxLines, isNull);
    expect(tester.widget<Text>(find.text(room.topic)).maxLines, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rooms reflow to two columns at medium content widths', (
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
            ]),
          ),
          200,
        );
      }),
    );
    addTearDown(api.client.close);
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

  testWidgets('room load failure has an inline retry and recovers', (
    tester,
  ) async {
    var attempts = 0;
    final api = _api(
      MockClient((_) async {
        attempts++;
        if (attempts == 1) return http.Response('', 503);
        return http.Response(
          jsonEncode(_page([_room('room-1', title: 'Available again')])),
          200,
        );
      }),
    );
    addTearDown(api.client.close);
    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();

    expect(
      find.text('Couldn’t complete that request. Try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Available again'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh retains the current feed when the request fails', (
    tester,
  ) async {
    var attempts = 0;
    final api = _api(
      MockClient((_) async {
        attempts++;
        if (attempts == 1) {
          return http.Response(
            jsonEncode(_page([_room('stale-room', title: 'Recent room')])),
            200,
          );
        }
        if (attempts == 2) return http.Response('', 503);
        return http.Response(
          jsonEncode(_page([_room('fresh-room', title: 'Fresh room')])),
          200,
        );
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(scrollable, const Offset(0, 360));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Recent room'), findsOneWidget);
    expect(
      find.text('Couldn’t complete that request. Try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again').last);
    await tester.pumpAndSettle();

    expect(attempts, 3);
    expect(find.text('Recent room'), findsNothing);
    expect(find.text('Fresh room'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a successful refresh replaces stale HTTP and live rows', (
    tester,
  ) async {
    var requests = 0;
    var subscriptions = 0;
    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(
            _page([
              if (++requests == 1)
                _room('stale-rest', title: 'Closed REST room', language: 'fr'),
              _room('open-room', title: 'Still open', language: 'fr'),
            ]),
          ),
          200,
        ),
      ),
    );
    addTearDown(api.client.close);
    await tester.pumpWidget(
      _app(
        api,
        const LiveDirectoryUpdate([], {}),
        directoryStream: (language) => Stream.value(
          LiveDirectoryUpdate([
            if (language == null && ++subscriptions == 1)
              const ListedRoom(
                'stale-live',
                'Closed live room',
                '',
                'fr',
                'Host',
                1,
              ),
          ], const {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Closed REST room'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RoomDiscoveryCard),
        matching: find.text('Closed live room'),
      ),
      findsOneWidget,
    );

    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();

    expect(requests, 2);
    expect(subscriptions, 2);
    expect(find.text('Closed REST room'), findsNothing);
    expect(find.text('Closed live room'), findsNothing);
    expect(find.text('Still open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room prompt prefills the native create form on a small phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = _api(
      MockClient((_) async {
        return http.Response(jsonEncode(_page([])), 200);
      }),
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
    expect(tester.takeException(), isNull);

    expect(find.textContaining('Today ·'), findsOneWidget);
    final bannerStart = find.descendant(
      of: find.byType(DailyConversationCard),
      matching: find.text('Start a room'),
    );
    await tester.ensureVisible(bannerStart);
    await tester.pumpAndSettle();
    await tester.tap(bannerStart);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final titleField = tester.widget<TextField>(find.byType(TextField));
    expect(titleField.controller!.text, isNotEmpty);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('practice-language-choice')),
        matching: find.text('French'),
      ),
      findsOneWidget,
    );
    final layoutError = tester.takeException();
    if (layoutError != null) debugPrint(layoutError.toString());
    expect(layoutError, isNull);
  });

  testWidgets('discovery remains usable in Arabic RTL with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = _api(
      MockClient(
        (_) async => http.Response(
          jsonEncode(
            _page([_room('room-1', title: 'A conversation', language: 'fr')]),
          ),
          200,
        ),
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

    expect(find.text('مقترح لك'), findsWidgets);
    await tester.scrollUntilVisible(
      find.byTooltip('لغات أخرى'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byTooltip('لغات أخرى'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Rooms uses the account language, saves a pick, and clears to All',
    (tester) async {
      final roomRequests = <String?>[];
      final accountWrites = <Object?>[];
      var savedLanguages = <String>['en'];
      final rooms = _api(
        MockClient((request) async {
          roomRequests.add(request.url.queryParameters['targetLanguage']);
          return http.Response(
            jsonEncode(
              _page([_room('room-1'), _room('room-2', language: 'fr')]),
            ),
            200,
          );
        }),
      );
      final prefs = _api(
        MockClient((request) async {
          expect(request.url.path, '/api/v1/users/me/preferences');
          if (request.method == 'PATCH') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            accountWrites.add(body);
            savedLanguages = List<String>.from(body['roomLanguages'] as List);
          }
          return http.Response(
            jsonEncode({
              'theme': 'LIGHT',
              'uiLanguage': 'en',
              'roomLanguages': savedLanguages,
            }),
            200,
          );
        }),
      );
      addTearDown(rooms.client.close);
      addTearDown(prefs.client.close);
      await tester.pumpWidget(
        _app(rooms, const LiveDirectoryUpdate([], {}), preferenceApi: prefs),
      );
      await tester.pumpAndSettle();
      expect(roomRequests, ['en']);
      expect(accountWrites, isEmpty);

      await tester.tap(find.text('French').first);
      await tester.pumpAndSettle();
      expect(roomRequests.last, 'fr');
      await tester.tap(find.text('All').first);
      await tester.pumpAndSettle();
      expect(roomRequests.last, isNull);
      expect(accountWrites, [
        {
          'roomLanguages': ['fr'],
        },
        {'roomLanguages': <String>[]},
      ]);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _app(rooms, const LiveDirectoryUpdate([], {}), preferenceApi: prefs),
      );
      await tester.pumpAndSettle();
      expect(roomRequests.last, isNull);
      expect(accountWrites, hasLength(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('changing language reloads the same first-page contract', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(_page([_room('room-1', language: 'en')])),
          200,
        );
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    expect(requests.first.url.queryParameters['targetLanguage'], 'fr');

    await tester.tap(find.byTooltip('More languages'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'en',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-option-en')));
    await tester.pumpAndSettle();

    expect(requests.last.url.queryParameters['targetLanguage'], 'en');
    expect(requests.last.url.queryParameters['size'], '20');
    expect(requests.last.url.queryParameters, isNot(contains('afterId')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty language results can broaden to all rooms', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = _api(
      MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(_page([])), 200);
      }),
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(_app(api, const LiveDirectoryUpdate([], {})));
    await tester.pumpAndSettle();
    expect(requests.first.url.queryParameters['targetLanguage'], 'fr');
    expect(find.text('No French rooms right now'), findsOneWidget);
    final allLanguages = find
        .widgetWithText(FilledButton, 'All languages')
        .last;
    expect(allLanguages, findsOneWidget);
    await tester.ensureVisible(allLanguages);
    await tester.pumpAndSettle();
    await tester.tap(allLanguages);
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
