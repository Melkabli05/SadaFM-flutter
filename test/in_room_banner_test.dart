import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_in_room_banner.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_cue.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _Member extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async =>
      const MemberProfile('me', 'Me', 'me', 'ar', ['en'], '', null);
}

class _Voice extends LiveVoice {
  _Voice(super.api);
  bool online = true,
      recovering = false,
      publishing = true,
      microphoneOn = false;
  final toggles = <bool>[];
  final levels = ValueNotifier(0);
  Set<String> speaking = {};
  Set<String> mutedParticipants = {};

  @override
  Listenable? participantListenable(String userId) => levels;

  @override
  bool? participantIsSpeaking(String userId) => speaking.contains(userId);

  @override
  bool? participantIsMuted(String userId) => mutedParticipants.contains(userId);

  @override
  void dispose() {
    levels.dispose();
    super.dispose();
  }

  int leaves = 0;
  String? selectedSuccessor;

  @override
  bool get connected => online;
  @override
  bool get reconnecting => recovering;
  @override
  bool get mayPublish => publishing;
  @override
  bool get micOn => microphoneOn;

  @override
  Future<void> microphone(bool enable) async {
    toggles.add(enable);
    microphoneOn = enable;
    notifyListeners();
  }

  @override
  Future<void> leave({String? successor}) async {
    leaves++;
    selectedSuccessor = successor;
    roomId = null;
    joined = null;
    notifyListeners();
  }
}

JoinedRoom _joined({
  String role = 'SPEAKER',
  bool muted = false,
  String host = 'host',
}) => JoinedRoom.fromJson({
  'role': role,
  'room': {
    'id': 'room',
    'title': 'French Bistro',
    'targetLanguage': 'fr',
    'participantCount': 2,
    'maxStageSeats': 8,
    'hostId': host,
    'host': {'displayName': 'Old host'},
  },
  'snapshot': {
    'speakers': [
      {'userId': host, 'displayName': 'Host $host'},
      if (role != 'LISTENER' && host != 'me')
        {'userId': 'me', 'displayName': 'Me'},
    ],
    'hostMuted': [if (muted) 'me'],
    'audience': {
      'audiencePreview': [
        if (role == 'HOST') {'userId': 'guest', 'displayName': 'Guest'},
      ],
      'hasMoreAudience': false,
      'nextCursor': null,
    },
  },
});

_Voice _voice(WidgetTester tester) {
  final client = MockClient(
    (_) async => throw StateError('Banner must not send requests'),
  );
  addTearDown(client.close);
  final voice =
      _Voice(
          RoomApi(
            ApiClient(
              origin: Uri.https('rooms.test'),
              client: client,
              accessToken: () async => 'fixture',
            ),
          ),
        )
        ..roomId = 'room'
        ..joined = _joined()
        ..fresh = true;
  addTearDown(voice.dispose);
  return voice;
}

Future<GoRouter> _pump(
  WidgetTester tester,
  _Voice voice, {
  Locale locale = const Locale('en'),
  String path = '/rooms',
}) async {
  final router = GoRouter(
    initialLocation: path,
    routes: [
      ShellRoute(
        builder: (context, state, child) => Scaffold(
          body: Column(
            children: [
              Expanded(child: child),
              LiveInRoomBanner(
                voice: voice,
                path: state.uri.path,
                compact: state.uri.path.startsWith('/chat/'),
              ),
            ],
          ),
        ),
        routes: [
          for (final route in [
            '/rooms',
            '/room/:id',
            '/people/:id',
            '/chat/:id',
          ])
            GoRoute(
              path: route,
              builder: (_, state) => Text('Page ${state.uri.path}'),
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        memberProfileProvider.overrideWith(_Member.new),
        configurationProvider.overrideWithValue(
          const MobileConfiguration(
            '',
            '',
            '',
            'https://users.test',
            'https://rooms.test',
          ),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: SadaTheme.light,
        darkTheme: SadaTheme.dark,
        highContrastDarkTheme: SadaTheme.highContrastDark,
        themeMode: locale.languageCode == 'ar'
            ? ThemeMode.dark
            : ThemeMode.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

final _bar = find.byKey(const ValueKey('live-room-return-bar'));
final _mic = find.byKey(const ValueKey('mini-room-mic'));
final _host = find.byKey(const ValueKey('mini-room-host'));
final _leave = find.byKey(const ValueKey('mini-room-leave'));
final _return = find.byKey(const ValueKey('mini-room-return'));

void main() {
  testWidgets('minimized speaking halo follows audible stage audio only', (
    tester,
  ) async {
    _size(tester, const Size(390, 844));
    final voice = _voice(tester);
    await _pump(tester, voice);
    final cue = find.byKey(const ValueKey('mini-room-speaking'));
    final before = tester.getRect(cue);
    bool showing() => tester.widget<RoomSpeakingCue>(cue).speaking;
    expect(showing(), isFalse);
    voice.speaking = {'listener-not-on-stage'};
    voice.levels.value++;
    await tester.pumpAndSettle();
    expect(showing(), isFalse);
    voice.speaking = {'host'};
    voice.levels.value++;
    await tester.pumpAndSettle();
    expect(showing(), isTrue);
    expect(tester.getRect(cue), before);
    voice.mutedParticipants = {'host'};
    voice.levels.value++;
    await tester.pumpAndSettle();
    expect(showing(), isFalse);
    expect(tester.getRect(cue), before);
  });

  testWidgets('web banner uses a low surface and a tonal chat variant', (
    tester,
  ) async {
    _size(tester, const Size(390, 844));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final voice = _voice(tester);
    final router = await _pump(tester, voice);
    final surface = find.byKey(const ValueKey('room-player-surface'));
    final wave = find.byKey(const ValueKey('room-player-waveform'));
    final scheme = Theme.of(tester.element(surface)).colorScheme;
    final card = tester.widget<Material>(surface);
    expect(card.color, scheme.surfaceContainerLowest);
    expect(card.elevation, 1);
    expect(
      (card.shape! as RoundedRectangleBorder).side.color,
      scheme.outlineVariant,
    );
    expect(tester.widget<AnimatedContainer>(wave).duration, Duration.zero);
    expect(tester.getCenter(wave).dx, lessThan(tester.getCenter(_host).dx));
    expect(tester.getCenter(_host).dx, lessThan(tester.getCenter(_return).dx));

    final micBefore = tester.getRect(_mic);
    await tester.tap(_mic);
    await tester.pumpAndSettle();
    expect(tester.getRect(_mic), micBefore);
    expect(
      tester.widget<IconButton>(_mic).style!.backgroundColor!.resolve({}),
      scheme.primaryContainer,
    );
    expect(
      tester.widget<IconButton>(_leave).style!.backgroundColor!.resolve({}),
      scheme.surfaceContainerHigh,
    );

    router.go('/chat/thread');
    await tester.pumpAndSettle();
    expect(tester.widget<Material>(surface).color, scheme.primaryContainer);
    expect(tester.widget<Material>(surface).elevation, 0);
    expect(wave, findsOneWidget);
    expect(_host, findsNothing);
    expect(_mic, findsOneWidget);
    expect(_leave, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a host leaving from the banner must select a successor', (
    tester,
  ) async {
    _size(tester, const Size(390, 844));
    final voice = _voice(tester)..joined = _joined(role: 'HOST', host: 'me');
    await _pump(tester, voice);
    await tester.tap(_leave);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('Choose the next host'), findsOneWidget);
    expect(voice.leaves, 0);
    await tester.tap(find.text('Guest'));
    await tester.pumpAndSettle();
    expect(voice.leaves, 1);
    expect(voice.selectedSuccessor, 'guest');
    expect(_bar, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'preview room player persists in a chat thread and above keyboard',
    (tester) async {
      _size(tester, const Size(390, 844));
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join room').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Minimize'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sada-nav-destination-2')));
      await tester.pumpAndSettle();
      final preview = find.byKey(const ValueKey('preview-room-return-bar'));
      expect(preview, findsOneWidget);
      await tester.tap(find.text('Chadia'));
      await tester.pumpAndSettle();
      expect(preview, findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('dm-composer')),
        'Draft',
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(preview).bottom, lessThanOrEqualTo(544));
      expect(
        tester.getRect(find.byKey(const ValueKey('dm-send'))).bottom,
        lessThanOrEqualTo(544),
      );
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: preview, matching: _return));
      await tester.pumpAndSettle();
      expect(preview, findsNothing);
      expect(find.byTooltip('Minimize'), findsOneWidget);
      await tester.tap(find.byTooltip('Minimize'));
      await tester.pumpAndSettle();
      expect(preview, findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'banner returns to room, follows host handoff and confirms leave',
    (tester) async {
      _size(tester, const Size(390, 844));
      final voice = _voice(tester);
      final router = await _pump(tester, voice);
      expect(_bar, findsOneWidget);
      expect(find.text('French Bistro'), findsOneWidget);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Muted'), findsOneWidget);
      expect(find.byTooltip('Open Host host’s profile'), findsOneWidget);

      await tester.tap(_mic);
      await tester.pumpAndSettle();
      expect(voice.toggles, [true]);
      expect(find.text('Mic on'), findsOneWidget);
      await tester.tap(_mic);
      await tester.pumpAndSettle();
      expect(voice.toggles, [true, false]);

      voice.joined = _joined(host: 'next');
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Open Host next’s profile'), findsOneWidget);
      await tester.tap(_host);
      await tester.pumpAndSettle();
      expect(find.text('Page /people/next'), findsOneWidget);
      expect(_bar, findsOneWidget);
      expect(_host, findsNothing);

      await tester.tap(_return);
      await tester.pumpAndSettle();
      expect(find.text('Page /room/room'), findsOneWidget);
      expect(_bar, findsNothing);

      router.go('/chat/thread');
      await tester.pumpAndSettle();
      expect(_bar, findsOneWidget);
      expect(_host, findsNothing);
      expect(_mic, findsOneWidget);
      expect(_leave, findsOneWidget);

      await tester.tap(_leave);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(voice.leaves, 0);
      expect(_bar, findsOneWidget);
      await tester.tap(_leave);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(voice.leaves, 1);
      expect(_bar, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'banner separates connection, permission, host mute and local mic state',
    (tester) async {
      _size(tester, const Size(390, 844));
      final voice = _voice(tester)
        ..joined = _joined(role: 'LISTENER')
        ..publishing = false;
      await _pump(tester, voice);
      expect(_mic, findsNothing);
      expect(find.text('Listening'), findsOneWidget);

      voice.joined = _joined(muted: true);
      voice.publishing = true;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(_mic).onPressed, isNull);
      expect(find.text('Muted by host'), findsOneWidget);

      voice.joined = _joined();
      voice.fresh = false;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(_mic).onPressed, isNull);
      expect(find.text('Updating microphone availability…'), findsOneWidget);

      voice.online = false;
      voice.recovering = true;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Reconnecting…'), findsOneWidget);
      expect(tester.widget<IconButton>(_mic).onPressed, isNull);
      expect(find.text('Connected'), findsNothing);

      voice.recovering = false;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Audio connection lost'), findsOneWidget);
      expect(tester.widget<IconButton>(_mic).onPressed, isNull);

      // In a transient permission/connection loss, local mute must remain safe.
      voice.microphoneOn = true;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(_mic).onPressed, isNotNull);
      await tester.tap(_mic);
      await tester.pumpAndSettle();
      expect(voice.toggles, [false]);

      voice.joined = null;
      voice.busy = true;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Joining…'), findsOneWidget);
      expect(_mic, findsNothing);
      voice.busy = false;
      voice.error = StateError('fixture connection failed');
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Audio connection failed'), findsOneWidget);
      voice.error = null;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Audio not connected'), findsOneWidget);

      voice.roomId = null;
      voice.notifyListeners();
      await tester.pumpAndSettle();
      expect(_bar, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'compact banner keeps return, mic and leave usable in large Arabic RTL',
    (tester) async {
      _size(tester, const Size(320, 640));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      addTearDown(tester.view.resetViewInsets);
      final voice = _voice(tester);
      await _pump(
        tester,
        voice,
        locale: const Locale('ar'),
        path: '/chat/thread',
      );

      expect(_host, findsNothing);
      for (final action in [_return, _mic, _leave]) {
        final size = tester.getSize(action);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getCenter(_return).dx,
        greaterThan(tester.getCenter(_leave).dx),
      );
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(740, 390);
      tester.view.viewInsets = const FakeViewPadding(bottom: 185);
      await tester.pumpAndSettle();
      expect(tester.getRect(_leave).bottom, lessThanOrEqualTo(205));
      expect(_return, findsOneWidget);
      expect(_mic, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
