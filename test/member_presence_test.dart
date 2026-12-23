import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/connections/presentation/screens/blocked_members_screen.dart';
import 'package:sadafm_mobile/features/people/presentation/screens/member_directory_screen.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_languages.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/public_member_screen.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _member = {
  'id': 'member-1',
  'displayName': 'Hana',
  'username': 'hana',
  'nativeLanguage': 'fr',
  'avatarUrl': null,
  'followedByMe': false,
};

ApiClient _api(http.Client client) => ApiClient(
  origin: Uri.https('service.test'),
  client: client,
  accessToken: () async => 'token',
);

Widget _app({
  required ApiClient userApi,
  required ApiClient roomApi,
  Locale locale = const Locale('en'),
  String initialLocation = '/people',
  double scale = 1,
  bool reduceMotion = false,
  LiveDirectoryUpdate? directory,
  bool usePublicApis = false,
  bool alreadyFollowing = false,
  LiveVoice? voice,
}) {
  final router = GoRouter(
    restorationScopeId: 'router',
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/people',
        builder: (_, _) => const MemberDirectoryScreen(),
      ),
      GoRoute(path: '/blocks', builder: (_, _) => const BlockedMembersScreen()),
      GoRoute(
        path: '/followers',
        builder: (_, _) => Consumer(
          builder: (_, ref, _) => ref
              .watch(memberProfileProvider)
              .when(
                data: (_) => const MemberDirectoryScreen(list: 'followers'),
                loading: () =>
                    const Scaffold(body: CircularProgressIndicator()),
                error: (error, _) => Text('$error'),
              ),
        ),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, state) =>
            Scaffold(body: Text('Chat ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/room/:id',
        builder: (_, state) =>
            Scaffold(body: Text('Room ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/people/:id',
        builder: (_, state) => _ProfileGate(
          state.pathParameters['id']!,
          preview: state.extra is MemberSummary
              ? state.extra as MemberSummary
              : null,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  return ProviderScope(
    overrides: [
      userClientProvider.overrideWithValue(userApi),
      roomClientProvider.overrideWithValue(roomApi),
      liveDirectoryProvider(null).overrideWith(
        (_) =>
            directory == null ? const Stream.empty() : Stream.value(directory),
      ),
      if (voice != null) liveVoiceProvider.overrideWithValue(voice),
      if (!usePublicApis)
        publicMemberLiveRoomProvider.overrideWith((_, _) async => 'room-live'),
      if (!usePublicApis)
        publicMemberProvider.overrideWith(
          (_, _) async => (
            member: const MemberProfile(
              'member-1',
              'Hana',
              'hana',
              'fr',
              [],
              '',
              null,
            ),
            following: alreadyFollowing,
            followers: 3,
            followsMe: true,
          ),
        ),
      memberProfileProvider.overrideWith(_TestMemberProfileController.new),
      profileLanguagesProvider.overrideWith(
        (_, _) async => const LanguageMatrix(
          nativeLanguages: ['fr'],
          learningLanguages: [],
        ),
      ),
      configurationProvider.overrideWithValue(
        const MobileConfiguration(
          '',
          '',
          '',
          'https://service.test',
          'https://service.test',
        ),
      ),
    ],
    child: MaterialApp.router(
      restorationScopeId: 'app',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: reduceMotion,
        ),
        child: child!,
      ),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

class _TestMemberProfileController extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('me', 'Me', 'me', 'en', ['fr'], '', null);
}

class _ProfileGate extends ConsumerWidget {
  const _ProfileGate(this.userId, {this.preview});
  final String userId;
  final MemberSummary? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(memberProfileProvider)
      .when(
        data: (_) => PublicMemberScreen(userId, preview: preview),
        error: (error, _) => Text('$error'),
        loading: () => const Scaffold(body: CircularProgressIndicator()),
      );
}

void main() {
  testWidgets('People language filters use the matching service contracts', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final requests = <http.Request>[];
    final userTransport = MockClient((request) async {
      requests.add(request);
      return http.Response(jsonEncode({'content': [], 'hasNext': false}), 200);
    });
    final roomTransport = MockClient((request) async {
      requests.add(request);
      return http.Response(jsonEncode([]), 200);
    });
    addTearDown(userTransport.close);
    addTearDown(roomTransport.close);

    await tester.pumpWidget(
      _app(userApi: _api(userTransport), roomApi: _api(roomTransport)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsNothing);
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(MenuItemButton, 'How partner matches work'),
      findsOneWidget,
    );
    expect(find.widgetWithText(MenuItemButton, 'Refresh'), findsOneWidget);
    await tester.tapAt(const Offset(3, 3));
    await tester.pumpAndSettle();

    // The view switcher comes first, followed by search and filters.
    final searchBar = find.byKey(const ValueKey('people-search'));
    expect(tester.widget<SearchBar>(searchBar).hintText, 'Search people');
    for (var index = 0; index < 2; index++) {
      final segment = find.byKey(ValueKey('people-mode-$index'));
      expect(segment, findsOneWidget);
      expect(
        tester.getBottomLeft(segment).dy,
        lessThan(tester.getTopLeft(searchBar).dy),
      );
      final button = find
          .ancestor(of: segment, matching: find.byType(TextButton))
          .first;
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    }
    expect(find.byTooltip('Connections'), findsNothing);
    expect(find.byKey(const ValueKey('people-mode-2')), findsNothing);
    expect(find.text('Connections'), findsNothing);
    expect(
      tester.getCenter(find.byKey(const ValueKey('people-filter-trigger'))).dy,
      closeTo(tester.getCenter(searchBar).dy, 1),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'French'));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/v1/users/matchmaking' &&
            request.url.queryParameters['learningLang'] == 'fr',
      ),
      isTrue,
    );

    await tester.tap(find.byKey(const ValueKey('people-filter-trigger')));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    final pending = requests.length;
    await tester.tap(find.byKey(const ValueKey('people-filter-learning-en')));
    await tester.pumpAndSettle();
    expect(requests, hasLength(pending));
    final selectedLearning = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('people-filter-learning-en')),
    );
    final filterColors = Theme.of(
      tester.element(find.byKey(const ValueKey('people-filter-learning-en'))),
    ).colorScheme;
    expect(selectedLearning.selected, isTrue);
    // Learning uses its own Lavender semantic role in both editor and
    // applied chip; spoken retains Ocean. The API assertions below are unchanged.
    expect(selectedLearning.selectedColor, filterColors.tertiaryContainer);
    expect(
      selectedLearning.labelStyle?.color,
      filterColors.onTertiaryContainer,
    );
    final selectedSpoken = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('people-filter-spoken-fr')),
    );
    expect(selectedSpoken.selected, isTrue);
    expect(selectedSpoken.selectedColor, filterColors.primaryContainer);

    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/v1/users/matchmaking' &&
            request.url.queryParameters['nativeLang'] == 'en' &&
            request.url.queryParameters['learningLang'] == 'fr',
      ),
      isTrue,
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('people-filter-trigger')),
        matching: find.byType(Badge),
      ),
      findsOneWidget,
    );
    expect(find.byType(InputChip), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'French'))
          .selected,
      isTrue,
    );
    expect(find.byKey(const ValueKey('people-applied-spoken')), findsNothing);
    final appliedLearning = find.byKey(
      const ValueKey('people-applied-learning'),
    );
    expect(
      tester.widget<InputChip>(appliedLearning).backgroundColor,
      Theme.of(tester.element(appliedLearning)).colorScheme.tertiaryContainer,
    );
    final exploreSegment = find.byKey(const ValueKey('people-mode-1'));
    await tester.tap(exploreSegment);
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/v1/users/explore' &&
            request.url.queryParameters['spokenLang'] == 'fr',
      ),
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('people-filter-trigger')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    final countBeforeCancel = requests.length;
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(countBeforeCancel));
    expect(find.byType(InputChip), findsNWidgets(2));

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('people-applied-learning')),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsOneWidget);
    expect(requests.last.url.queryParameters['learningLang'], isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Say hi opens a conversation without sending a message', (
    tester,
  ) async {
    final writes = <http.Request>[];
    final userTransport = MockClient((request) async {
      if (request.method == 'POST') {
        writes.add(request);
        return http.Response(
          jsonEncode({
            'id': 'hana-thread',
            'peerId': 'member-1',
            'state': 'PENDING_REQUEST',
            'incomingRequest': false,
            'lastMessageAt': '2026-12-01T10:00:00Z',
            'muted': false,
            'archived': false,
            'unreadCount': 0,
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'content': [
            {
              ..._member,
              'matchExplanation': {
                'score': 95,
                'reasons': [
                  {
                    'code': 'NATIVE_TARGET_MATCH',
                    'values': ['fr'],
                  },
                  {
                    'code': 'SHARED_INTERESTS',
                    'values': ['RUNNING'],
                  },
                  {
                    'code': 'SHARED_OBJECTIVES',
                    'values': ['TRAVEL'],
                  },
                ],
              },
            },
          ],
          'hasNext': false,
        }),
        200,
      );
    });
    final roomTransport = MockClient((_) async => http.Response('[]', 200));
    addTearDown(userTransport.close);
    addTearDown(roomTransport.close);
    await tester.pumpWidget(
      _app(userApi: _api(userTransport), roomApi: _api(roomTransport)),
    );
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    expect(find.text('Follow'), findsNothing);
    expect(find.text('You both like running'), findsOneWidget);
    expect(find.textContaining('Learning for the same reason'), findsNothing);
    await tester.tap(find.text('Say hi'));
    await tester.pumpAndSettle();
    expect(find.text('Chat hana-thread'), findsOneWidget);
    expect(writes.map((request) => request.url.path), [
      '/api/v1/dm/conversations/member-1',
    ]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsOneWidget);
  });

  testWidgets('Explore sends the search and filters together on every page', (
    tester,
  ) async {
    final exploreRequests = <Uri>[];
    final userTransport = MockClient((request) async {
      final uri = request.url;
      if (uri.path.endsWith('/explore')) exploreRequests.add(uri);
      final firstFilteredPage =
          uri.queryParameters['q'] == 'Hana' &&
          uri.queryParameters['spokenLang'] == 'fr' &&
          !uri.queryParameters.containsKey('afterId');
      return http.Response(
        jsonEncode({
          'content': [
            uri.queryParameters.containsKey('afterId')
                ? {..._member, 'id': 'member-2', 'displayName': 'Hana 2'}
                : _member,
          ],
          'hasNext': firstFilteredPage,
          if (firstFilteredPage) ...{
            'nextAfterId': 'member-1',
            'nextAfterCreatedAt': '2026-12-01T10:00:00Z',
          },
        }),
        200,
      );
    });
    final roomTransport = MockClient((_) async => http.Response('[]', 200));
    addTearDown(userTransport.close);
    addTearDown(roomTransport.close);
    await tester.pumpWidget(
      _app(userApi: _api(userTransport), roomApi: _api(roomTransport)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'French'));
    await tester.pumpAndSettle();
    final search = find.descendant(
      of: find.byKey(const ValueKey('people-search')),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, 'Hana');
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pumpAndSettle();
    expect(exploreRequests.last.queryParameters, containsPair('q', 'Hana'));
    expect(
      exploreRequests.last.queryParameters,
      containsPair('spokenLang', 'fr'),
    );
    final more = find.text('More partners');
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(
      exploreRequests.last.queryParameters,
      containsPair('afterId', 'member-1'),
    );
    expect(exploreRequests.last.queryParameters, containsPair('q', 'Hana'));
    expect(
      exploreRequests.last.queryParameters,
      containsPair('spokenLang', 'fr'),
    );

    final all = find.text('Search all people');
    await tester.ensureVisible(all);
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(exploreRequests.last.queryParameters, containsPair('q', 'Hana'));
    expect(exploreRequests.last.queryParameters['spokenLang'], isNull);
    expect(exploreRequests.last.queryParameters['afterId'], isNull);
    expect(tester.widget<TextField>(search).controller!.text, 'Hana');
  });

  testWidgets('people search is restored and queried again after restart', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final members = [
      for (var index = 0; index < 24; index++)
        {
          ..._member,
          'id': 'member-$index',
          'displayName': 'Hana $index',
          'username': 'hana_$index',
        },
    ];
    final requests = <http.Request>[];
    final userTransport = MockClient((request) async {
      requests.add(request);
      final response = {'content': members, 'hasNext': false};
      return http.Response(jsonEncode(response), 200);
    });
    final roomTransport = MockClient((request) async {
      requests.add(request);
      return http.Response(jsonEncode([]), 200);
    });
    addTearDown(userTransport.close);
    addTearDown(roomTransport.close);

    await tester.pumpWidget(
      _app(userApi: _api(userTransport), roomApi: _api(roomTransport)),
    );
    await tester.pumpAndSettle();

    final search = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, 'Hana');
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pumpAndSettle();
    expect(
      requests.where(
        (request) =>
            request.url.path == '/api/v1/users/explore' &&
            request.url.queryParameters['q'] == 'Hana',
      ),
      hasLength(1),
    );

    await tester.tap(find.byKey(const ValueKey('people-mode-0')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, isEmpty);
    await tester.tap(find.byKey(const ValueKey('people-mode-1')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, 'Hana');

    await tester.tap(find.text('Hana 0'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicMemberScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, 'Hana');

    final scrollable = find
        .descendant(
          of: find.byType(PageBody),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -700));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(offset, greaterThan(0));

    final searchesBeforeRestart = requests
        .where(
          (request) =>
              request.url.path.endsWith('/explore') &&
              request.url.queryParameters['q'] == 'Hana',
        )
        .length;
    await tester.restartAndRestore();
    await tester.pumpAndSettle();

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
    expect(tester.widget<TextField>(restoredSearch).controller!.text, 'Hana');
    expect(
      requests.where(
        (request) =>
            request.url.path == '/api/v1/users/explore' &&
            request.url.queryParameters['q'] == 'Hana',
      ),
      hasLength(searchesBeforeRestart + 1),
    );
  });

  testWidgets('the filter surface adapts to wide and enlarged Arabic windows', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(820, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final transport = MockClient(
      (_) async =>
          http.Response(jsonEncode({'content': [], 'hasNext': false}), 200),
    );
    addTearDown(transport.close);

    await tester.pumpWidget(
      _app(userApi: _api(transport), roomApi: _api(transport)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('people-filter-trigger')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(320, 760);
    await tester.pumpWidget(
      _app(
        userApi: _api(transport),
        roomApi: _api(transport),
        locale: const Locale('ar'),
        scale: 2,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('people-filter-trigger')));
    await tester.pumpAndSettle();
    expect(find.byType(MemberDirectoryFilterSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a longer filter list searches inside the same native sheet', (
    tester,
  ) async {
    PeopleFiltersSelection? value;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                value = await showModalBottomSheet<PeopleFiltersSelection>(
                  context: context,
                  isScrollControlled: true,
                  builder: (context) => const SizedBox(
                    height: 600,
                    child: MemberDirectoryFilterSheet(
                      spokenOptions: [
                        (code: 'fr', label: 'French'),
                        (code: 'es', label: 'Spanish'),
                        (code: 'ar', label: 'Arabic'),
                        (code: 'en', label: 'English'),
                        (code: 'de', label: 'German'),
                        (code: 'ja', label: 'Japanese'),
                      ],
                      learningOptions: [],
                      spokenLanguage: null,
                      learningLanguage: null,
                    ),
                  ),
                );
              },
              child: const Text('Open test filters'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open test filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search languages'));
    await tester.pumpAndSettle();
    expect(find.byType(LanguagePickerContent), findsOneWidget);
    expect(find.byType(LanguagePickerScreen), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'nihongo',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-option-ja')));
    await tester.pumpAndSettle();
    expect(value, isNull);
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(value?.spokenLanguage, 'ja');
  });

  testWidgets('a live discovery row opens the profile to join its room', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final requests = <http.Request>[];
    final userTransport = MockClient((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'content': [_member],
          'hasNext': false,
        }),
        200,
      );
    });
    final roomTransport = MockClient((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode([
          {'userId': 'member-1', 'live': true, 'roomId': 'room-live'},
        ]),
        200,
      );
    });
    addTearDown(userTransport.close);
    addTearDown(roomTransport.close);

    await tester.pumpWidget(
      _app(
        userApi: _api(userTransport),
        roomApi: _api(roomTransport),
        locale: const Locale('ar'),
        directory: const LiveDirectoryUpdate([
          ListedRoom('room-live', 'Evening French practice', '', 'fr', null, 2),
        ], {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hana'), findsOneWidget);
    expect(find.text('مباشر'), findsOneWidget);
    expect(find.text('انضم إلى الغرفة المباشرة'), findsNothing);
    final presenceRequest = requests.singleWhere(
      (request) => request.url.path.endsWith('/voice-rooms/presence/batch'),
    );
    expect(presenceRequest.method, 'POST');
    expect(jsonDecode(presenceRequest.body), {
      'userIds': ['member-1'],
    });
    expect(presenceRequest.headers['authorization'], 'Bearer token');

    await tester.tap(find.text('Hana'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicMemberScreen), findsOneWidget);
    final join = find.text('انضم إلى الغرفة المباشرة');
    await tester.scrollUntilVisible(join, 140);
    await tester.ensureVisible(join);
    await tester.pumpAndSettle();
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(find.text('Room room-live'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'connection tabs switch real lists and search loaded rows locally',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final calls = <String>[];
      final userTransport = MockClient((request) async {
        calls.add(request.url.path);
        if (request.url.path == '/api/v1/notifications') {
          expect(request.method, 'GET');
          return http.Response(
            jsonEncode({
              'content': [
                {
                  'id': 'new',
                  'type': 'NEW_FOLLOWER',
                  'createdAt': '2026-12-19T12:00:00Z',
                  'actorId': 'member-1',
                  'read': false,
                },
                {
                  'id': 'previously-read',
                  'type': 'NEW_FOLLOWER',
                  'createdAt': '2026-12-18T12:00:00Z',
                  'actorId': 'member-2',
                  'read': true,
                },
              ],
            }),
            200,
          );
        }
        final isFollowing = request.url.path.endsWith('/following');
        return http.Response(
          jsonEncode({
            'content': [
              if (isFollowing)
                {
                  ..._member,
                  'id': 'member-2',
                  'displayName': 'Yuki',
                  'username': 'yuki',
                  'followedByMe': true,
                  'followsMe': true,
                  'countryCode': 'JP',
                }
              else
                {..._member, 'followsMe': true, 'countryCode': 'FR'},
            ],
            'total': 1,
          }),
          200,
        );
      });
      final roomTransport = MockClient((_) async => http.Response('[]', 200));
      addTearDown(userTransport.close);
      addTearDown(roomTransport.close);
      await tester.pumpWidget(
        _app(
          userApi: _api(userTransport),
          roomApi: _api(roomTransport),
          initialLocation: '/followers',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Connections'), findsOneWidget);
      expect(find.text('Hana'), findsOneWidget);
      expect(find.text('France'), findsOneWidget);
      expect(find.text('Follows you'), findsOneWidget);
      expect(find.text('Follow back'), findsOneWidget);
      expect(find.text('New follower'), findsOneWidget);
      final tabs = find.byType(TabBar);
      expect(DefaultTabController.of(tester.element(tabs)).index, 0);
      await tester.enterText(find.byType(SearchBar), 'France');
      await tester.pumpAndSettle();
      expect(find.text('Hana'), findsOneWidget);
      await tester.enterText(find.byType(SearchBar), 'x');
      await tester.pumpAndSettle();
      expect(find.text('Hana'), findsNothing);
      expect(calls, ['/api/v1/users/me/followers', '/api/v1/notifications']);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: tabs, matching: find.text('Following')),
      );
      await tester.pumpAndSettle();
      expect(DefaultTabController.of(tester.element(tabs)).index, 1);
      expect(find.text('Yuki'), findsOneWidget);
      expect(find.text('Japan'), findsOneWidget);
      expect(find.text('You follow each other'), findsOneWidget);
      expect(find.text('New follower'), findsNothing);
      expect(calls, [
        '/api/v1/users/me/followers',
        '/api/v1/notifications',
        '/api/v1/users/me/following',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('blocked people use local name, username and language search', (
    tester,
  ) async {
    final calls = <String>[];
    final transport = MockClient((request) async {
      calls.add(request.url.path);
      return http.Response(
        jsonEncode([
          {..._member, 'countryCode': 'FR'},
          {
            ..._member,
            'id': 'member-2',
            'displayName': 'Yuki',
            'username': 'yuki',
            'nativeLanguage': 'ja',
          },
        ]),
        200,
      );
    });
    addTearDown(transport.close);
    await tester.pumpWidget(
      _app(
        userApi: _api(transport),
        roomApi: _api(transport),
        initialLocation: '/blocks',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hana'), findsOneWidget);
    expect(find.text('Yuki'), findsOneWidget);
    for (final query in ['@hana', 'French', 'France']) {
      await tester.enterText(find.byType(SearchBar), query);
      await tester.pumpAndSettle();
      expect(find.text('Hana'), findsOneWidget);
      expect(find.text('Yuki'), findsNothing);
    }
    await tester.enterText(find.byType(SearchBar), 'absent');
    await tester.pumpAndSettle();
    expect(find.text('Hana'), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Yuki'), findsOneWidget);
    expect(calls, ['/api/v1/users/me/blocks']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'blocked people keep identity readable on a narrow enlarged RTL window',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final transport = MockClient(
        (_) async => http.Response(jsonEncode([_member]), 200),
      );
      addTearDown(transport.close);
      await tester.pumpWidget(
        _app(
          userApi: _api(transport),
          roomApi: _api(transport),
          initialLocation: '/blocks',
          locale: const Locale('ar'),
          scale: 2,
        ),
      );
      await tester.pumpAndSettle();
      final name = find.text('Hana');
      final button = find.widgetWithText(
        TextButton,
        lookupAppLocalizations(const Locale('ar')).unblock,
      );
      expect(name, findsOneWidget);
      expect(tester.getRect(name).height, lessThan(60));
      expect(
        tester.getRect(button).top,
        greaterThan(tester.getRect(name).bottom),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'People opens known identity instantly, then room independently and returns to search',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final detail = Completer<http.Response>();
      final presence = Completer<http.Response>();
      final writes = <String>[];
      final userTransport = MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'POST') {
          writes.add(path);
          return http.Response(
            jsonEncode({
              'id': 'hana-thread',
              'peerId': 'member-1',
              'state': 'PENDING_REQUEST',
              'incomingRequest': false,
              'lastMessageAt': '2026-12-01T10:00:00Z',
              'muted': false,
              'archived': false,
              'unreadCount': 0,
            }),
            200,
          );
        }
        if (path == '/api/v1/users/member-1') return detail.future;
        return http.Response(
          jsonEncode({
            'content': [_member],
            'hasNext': false,
          }),
          200,
        );
      });
      final roomTransport = MockClient((request) async {
        if (request.method == 'POST') return http.Response('[]', 200);
        return presence.future;
      });
      addTearDown(userTransport.close);
      addTearDown(roomTransport.close);
      await tester.pumpWidget(
        _app(
          userApi: _api(userTransport),
          roomApi: _api(roomTransport),
          usePublicApis: true,
          directory: const LiveDirectoryUpdate([
            ListedRoom(
              'room-live',
              'Evening French practice',
              '',
              'fr',
              null,
              2,
            ),
          ], {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Hana');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hana').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PublicMemberScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PublicMemberScreen),
          matching: find.text('Hana'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PublicMemberScreen),
          matching: find.text('Speaks French'),
        ),
        findsOneWidget,
      );
      final semantics = tester.ensureSemantics();
      try {
        expect(find.bySemanticsLabel('They speak: French'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
      expect(find.text('Follow'), findsNothing);
      expect(find.text('Join live room'), findsNothing);

      detail.complete(
        http.Response(
          jsonEncode({
            ..._member,
            'displayName': 'Hana Z.',
            'bio': 'Conversation in everyday French',
            'learningLanguages': [
              {'languageCode': 'en'},
            ],
            'socialStats': {'followedByMe': false, 'followerCount': 3},
            'matchExplanation': {
              'score': 82,
              'reasons': [
                {
                  'code': 'NATIVE_TARGET_MATCH',
                  'values': ['fr'],
                },
                {
                  'code': 'SHARED_INTERESTS',
                  'values': ['MUSIC'],
                },
                {
                  'code': 'SHARED_OBJECTIVES',
                  'values': ['TRAVEL'],
                },
              ],
            },
          }),
          200,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hana Z.'), findsOneWidget);
      expect(find.text('Join live room'), findsNothing);
      expect(find.text('Compatibility'), findsNothing);
      expect(find.text('82%'), findsNothing);
      expect(find.text('You both like music'), findsOneWidget);
      expect(find.textContaining('Learning for the same reason'), findsNothing);
      expect(writes, isEmpty);

      presence.complete(
        http.Response(
          '{"userId":"member-1","live":true,"roomId":"room-live"}',
          200,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Join live room').hitTestable(), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Join live room')).dy,
        lessThan(tester.getTopLeft(find.text('Languages')).dy),
      );
      await tester.tap(find.text('Say hi'));
      await tester.pumpAndSettle();
      expect(find.text('Chat hana-thread'), findsOneWidget);
      expect(writes, ['/api/v1/dm/conversations/member-1']);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Message'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hana'), findsNWidgets(2)); // Query and matching row.
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Hana',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'public profile top keeps safety and following actions separate',
    (tester) async {
      final writes = <String>[];
      final reads = <String>[];
      final transport = MockClient((request) async {
        if (request.method != 'GET') {
          writes.add(request.url.path);
          return http.Response('', 204);
        }
        reads.add(request.url.path);
        if (request.url.path.endsWith('/live-notifications')) {
          return http.Response('{"muted":false}', 200);
        }
        return http.Response('{"content":[],"hasNext":false}', 200);
      });
      addTearDown(transport.close);
      await tester.pumpWidget(
        _app(
          userApi: _api(transport),
          roomApi: _api(transport),
          initialLocation: '/people/member-1',
          alreadyFollowing: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Share profile'), findsOneWidget);
      final greeting = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Say hi'),
      );
      final following = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Following'),
      );
      expect(find.byIcon(Icons.waving_hand_outlined), findsOneWidget);
      expect(greeting.style?.shape?.resolve({}), SadaShapes.actionGroupStart);
      expect(following.style?.shape?.resolve({}), SadaShapes.actionGroupEnd);
      expect(
        greeting.style?.shape?.resolve({WidgetState.pressed}),
        SadaShapes.medium,
      );
      expect(greeting.style?.animationDuration, SadaMotion.fast);
      expect(find.text('Live alerts'), findsNothing);

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      expect(find.text('Copy link'), findsNothing);
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(find.text('Block this person?'), findsOneWidget);
      expect(writes, isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(writes, isEmpty);
      expect(find.byType(PublicMemberScreen), findsOneWidget);

      await tester.tap(find.text('Following'));
      await tester.pumpAndSettle();
      expect(find.text('Live alerts'), findsOneWidget);
      expect(find.text('Unfollow'), findsOneWidget);
      await tester.tap(find.text('Live alerts'));
      await tester.pumpAndSettle();
      expect(
        find.text('Get notified when Hana starts a room.'),
        findsOneWidget,
      );
      expect(
        reads,
        contains('/api/v1/users/member-1/follow/live-notifications'),
      );
      expect(writes, isEmpty);
    },
  );

  testWidgets('public profile stays usable at 200% Arabic RTL', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final transport = MockClient((_) async => http.Response('', 404));
    addTearDown(transport.close);
    await tester.pumpWidget(
      _app(
        userApi: _api(transport),
        roomApi: _api(transport),
        initialLocation: '/people/member-1',
        locale: const Locale('ar'),
        scale: 2,
        reduceMotion: true,
        directory: const LiveDirectoryUpdate([
          ListedRoom('room-live', 'محادثة بالفرنسية', '', 'fr', null, 2),
        ], {}),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(PublicMemberScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text(context.l.profile), findsOneWidget);
    final greeting = find.text(context.l.peopleQuickHi);
    final follow = find.text(context.l.alertFollowBack);
    final style = tester
        .widget<FilledButton>(
          find.widgetWithText(FilledButton, context.l.peopleQuickHi),
        )
        .style;
    expect(style?.shape?.resolve({}), SadaShapes.pill);
    expect(style?.animationDuration, Duration.zero);
    expect(
      tester.getTopLeft(greeting).dy,
      lessThan(tester.getTopLeft(follow).dy),
    );

    await tester.scrollUntilVisible(find.text(context.l.joinLiveRoom), 120);
    // A tall localized button can enter the viewport before its center does.
    // Complete the scroll and assert the actual touch target is reachable.
    await tester.ensureVisible(find.text(context.l.joinLiveRoom));
    await tester.pumpAndSettle();
    expect(find.text(context.l.joinLiveRoom).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a joined profile room offers Return to room', (tester) async {
    final transport = MockClient((_) async => http.Response('', 404));
    final voice = LiveVoice(RoomApi(_api(transport)))..roomId = 'room-live';
    addTearDown(transport.close);
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      _app(
        userApi: _api(transport),
        roomApi: _api(transport),
        voice: voice,
        initialLocation: '/people/member-1',
        directory: const LiveDirectoryUpdate([
          ListedRoom('room-live', 'Evening French practice', '', 'fr', null, 2),
        ], {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Return to room').hitTestable(), findsOneWidget);
    expect(find.text('Join live room'), findsNothing);
    await tester.tap(find.text('Return to room'));
    await tester.pumpAndSettle();
    expect(find.text('Room room-live'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a public profile can be joined while its owner is live', (
    tester,
  ) async {
    final transport = MockClient((_) async => http.Response('', 404));
    addTearDown(transport.close);

    await tester.pumpWidget(
      _app(
        userApi: _api(transport),
        roomApi: _api(transport),
        initialLocation: '/people/member-1',
        directory: const LiveDirectoryUpdate([
          ListedRoom('unrelated', 'Unrelated room', '', 'fr', null, 99),
          ListedRoom('room-live', 'Evening French practice', '', 'fr', null, 2),
        ], {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hana'), findsOneWidget);
    expect(find.text('Follow back'), findsOneWidget);
    expect(find.text('Join live room').hitTestable(), findsOneWidget);
    expect(find.text('Evening French practice'), findsOneWidget);
    expect(find.text('2 participants'), findsOneWidget);
    expect(find.text('Unrelated room'), findsNothing);
    await tester.tap(find.text('Join live room'));
    await tester.pumpAndSettle();
    expect(find.text('Room room-live'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an explicit room closure hides the public profile room action', (
    tester,
  ) async {
    final transport = MockClient((_) async => http.Response('', 404));
    addTearDown(transport.close);
    await tester.pumpWidget(
      _app(
        userApi: _api(transport),
        roomApi: _api(transport),
        initialLocation: '/people/member-1',
        directory: const LiveDirectoryUpdate([], {'room-live'}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hana'), findsOneWidget);
    expect(find.text('Join live room'), findsNothing);
    expect(find.text('Live'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hidden or offline presence does not reveal a room link', (
    tester,
  ) async {
    final userTransport = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'content': [_member],
          'hasNext': false,
        }),
        200,
      );
    });
    final roomTransport = MockClient((request) async {
      return http.Response(
        jsonEncode([
          {'userId': 'member-1', 'live': false, 'roomId': null},
        ]),
        200,
      );
    });
    addTearDown(userTransport.close);
    addTearDown(roomTransport.close);

    await tester.pumpWidget(
      _app(userApi: _api(userTransport), roomApi: _api(roomTransport)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hana'), findsOneWidget);
    expect(find.text('Join live room'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'presence service errors do not hide people or show false status',
    (tester) async {
      final userTransport = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'content': [_member],
            'hasNext': false,
          }),
          200,
        );
      });
      final roomTransport = MockClient((request) async {
        return http.Response('', 503);
      });
      addTearDown(userTransport.close);
      addTearDown(roomTransport.close);

      await tester.pumpWidget(
        _app(userApi: _api(userTransport), roomApi: _api(roomTransport)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hana'), findsOneWidget);
      expect(find.text('Join live room'), findsNothing);
      expect(find.text('Try again'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'public profiles use the visibility-filtered single-presence route',
    () async {
      final requests = <http.Request>[];
      final userTransport = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'id': 'member-1',
            'displayName': 'Hana',
            'username': 'hana',
            'nativeLanguage': 'fr',
            'learningLanguages': [],
            'bio': '',
            'avatarUrl': null,
            'socialStats': {
              'followedByMe': false,
              'followsMe': true,
              'followerCount': 3,
            },
          }),
          200,
        );
      });
      final roomTransport = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'userId': 'member-1',
            'live': true,
            'roomId': 'room-live',
          }),
          200,
        );
      });
      addTearDown(userTransport.close);
      addTearDown(roomTransport.close);
      final container = ProviderContainer(
        overrides: [
          userClientProvider.overrideWithValue(_api(userTransport)),
          roomClientProvider.overrideWithValue(_api(roomTransport)),
        ],
      );
      addTearDown(container.dispose);

      final profile = await container.read(
        publicMemberProvider('member-1').future,
      );

      expect(
        await container.read(publicMemberLiveRoomProvider('member-1').future),
        'room-live',
      );
      expect(profile.followsMe, isTrue);
      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        contains('GET /api/v1/voice-rooms/presence/member-1'),
      );
    },
  );
}
