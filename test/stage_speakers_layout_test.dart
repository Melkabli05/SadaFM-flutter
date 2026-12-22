import 'package:flutter_test/flutter_test.dart';

import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_name.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_stage_speaker_tile.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _speaker(String id, String name) => {
  'userId': id,
  'displayName': name,
  'avatarUrl': null,
  'nativeLanguage': 'ar',
};

JoinedRoom _room({int extraSpeakers = 0, List<String> hostMuted = const []}) =>
    JoinedRoom.fromJson({
      'role': 'LISTENER',
      'isModerator': false,
      'room': {
        'id': 'room-1',
        'title': 'Practice',
        'topic': '',
        'hostId': 'host',
        'targetLanguage': 'fr',
        'maxStageSeats': extraSpeakers == 0 ? 8 : 12,
        'participantCount': 4 + extraSpeakers,
        'host': {'userId': 'host', 'displayName': 'مريم'},
      },
      'snapshot': {
        'speakers': [
          _speaker('host', 'مريم'),
          _speaker('speaker-2', 'سلمى'),
          _speaker('speaker-3', 'ياسين'),
          _speaker('speaker-4', 'ليلى'),
          for (var index = 5; index < 5 + extraSpeakers; index++)
            _speaker('speaker-$index', 'Guest $index'),
        ],
        'audienceCount': 0,
        'audience': {
          'audiencePreview': [],
          'hasMoreAudience': false,
          'nextCursor': null,
        },
        'moderators': [],
        'hostMuted': hostMuted,
        'handRaiseProfiles': [],
        'handRaiseQueue': [],
        'pendingInvites': [],
        'chat': {
          'comments': [],
          'topic': null,
          'muted': false,
          'mutedUsers': [],
          'reactions': [],
        },
        'engagement': {},
      },
    });

class _SpeakingVoice extends LiveVoice {
  _SpeakingVoice(super.api);

  bool speaking = true;
  bool muted = false;
  String? onlySpeaking;
  int? timeLeft;

  void updateAudio({required bool speaking, bool muted = false}) {
    this.speaking = speaking;
    this.muted = muted;
    notifyListeners();
  }

  @override
  Listenable? participantListenable(String userId) => this;

  @override
  bool? participantIsSpeaking(String userId) =>
      speaking && (onlySpeaking == null || onlySpeaking == userId);

  @override
  int? microMicSecondsRemaining(String userId) =>
      userId == 'speaker-2' ? timeLeft : null;

  @override
  bool? participantIsMuted(String userId) => muted;
}

void main() {
  testWidgets(
    'shared preview and live tiles keep large-text timers out of avatars',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 720);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final voice = _SpeakingVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient(
              (_) async => throw StateError('Unexpected call'),
            ),
            accessToken: () async => 'token',
          ),
        ),
      )..timeLeft = 25;
      addTearDown(voice.dispose);
      final semantics = tester.ensureSemantics();
      try {
        const preview = DemoRoom(
          'english',
          'Practice',
          'en',
          'Adam',
          4,
          entry: DemoRoomEntry.moderator,
          previewSpeaker: 'Jilali',
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            theme: SadaTheme.highContrastDark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    StageSpeakers(
                      voice: voice,
                      room: _room(hostMuted: ['speaker-2']),
                      currentUserId: 'listener',
                      allSpeakers: true,
                    ),
                    ParticipantStage(
                      room: preview,
                      session: const RoomSession(
                        room: preview,
                        microMicTurnSeconds: 25,
                      ),
                      allSpeakers: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final live = find.byKey(
          const ValueKey('room-speaker-status-speaker-2'),
        );
        final demo = find.byKey(const ValueKey('preview-stage-speaker-Jilali'));
        expect(tester.widget<RoomStageSpeakerTile>(live).seconds, 25);
        expect(tester.widget<RoomStageSpeakerTile>(demo).seconds, 25);
        final localizations = AppLocalizations.of(tester.element(live))!;
        for (final tile in [live, demo]) {
          expect(
            find.descendant(
              of: tile,
              matching: find.byType(RoomShortTurnBadge),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: tile,
              matching: find.text(localizations.microMicSecondsLeft(25)),
            ),
            findsOneWidget,
          );
          expect(
            tester.getSemantics(tile).label,
            contains(localizations.microMicSecondsLeft(25)),
          );
        }
        expect(
          tester
              .widget<RoomSpeakingRing>(
                find.byKey(const ValueKey('room-speaking-ring-speaker-2')),
              )
              .speaking,
          isFalse,
        );
        expect(
          tester.getSemantics(live).label,
          contains(localizations.roomBannerMutedByHost),
        );
        expect(
          tester.getSemantics(demo).label,
          contains(localizations.moderatorRole),
        );
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('compact stage follows active speaker and host mute wins', (
    tester,
  ) async {
    final voice =
        _SpeakingVoice(
            RoomApi(
              ApiClient(
                origin: Uri.https('rooms.test'),
                client: MockClient(
                  (_) async => throw StateError('Unexpected call'),
                ),
                accessToken: () async => 'token',
              ),
            ),
          )
          ..onlySpeaking = 'speaker-2'
          ..timeLeft = 25;
    addTearDown(voice.dispose);
    final semantics = tester.ensureSemantics();
    Widget stage(bool compact, {List<String> muted = const []}) => MaterialApp(
      theme: SadaTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: StageSpeakers(
          voice: voice,
          room: _room(hostMuted: muted),
          currentUserId: 'listener',
          compact: compact,
          summaryOnly: compact,
        ),
      ),
    );
    await tester.pumpWidget(stage(true));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('room-speaker-profile-speaker-2')),
      findsOneWidget,
    );
    expect(find.text('25'), findsOneWidget);

    await tester.pumpWidget(stage(false, muted: ['speaker-2']));
    await tester.pumpAndSettle();
    final status = tester.getSemantics(
      find.byKey(const ValueKey('room-speaker-status-speaker-2')),
    );
    expect(status.label, contains('Muted by host'));
    expect(status.label, contains('25s left'));
    final ring = tester.widget<RoomSpeakingRing>(
      find.byKey(const ValueKey('room-speaking-ring-speaker-2')),
    );
    expect(ring.speaking, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets(
    'speaker state is available on focus without live announcements',
    (tester) async {
      final voice = _SpeakingVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient(
              (_) async => throw StateError('Unexpected call'),
            ),
            accessToken: () async => 'token',
          ),
        ),
      );
      addTearDown(voice.dispose);
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StageSpeakers(
              voice: voice,
              room: _room(),
              currentUserId: 'listener',
            ),
          ),
        ),
      );

      final speakerStatus = tester.getSemantics(
        find.byKey(const ValueKey('room-speaker-status-host')),
      );
      expect(speakerStatus.label, contains('Speaking'));
      expect(speakerStatus.label, contains('Host'));
      expect(speakerStatus.flagsCollection.isLiveRegion, isFalse);
      semantics.dispose();
    },
  );

  for (final (compact, reduceMotion) in [(false, false), (true, true)]) {
    testWidgets(
      'speaking ring follows audio: compact=$compact reduce=$reduceMotion',
      (tester) async {
        final voice = _SpeakingVoice(
          RoomApi(
            ApiClient(
              origin: Uri.https('rooms.test'),
              client: MockClient(
                (_) async => throw StateError('Unexpected call'),
              ),
              accessToken: () async => 'token',
            ),
          ),
        )..speaking = false;
        addTearDown(voice.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: SadaTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
            home: Scaffold(
              body: StageSpeakers(
                voice: voice,
                room: _room(),
                currentUserId: 'listener',
                compact: compact,
              ),
            ),
          ),
        );

        final ring = find.byKey(const ValueKey('room-speaking-ring-host'));
        final paint = find
            .descendant(
              of: ring,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is DecoratedBox &&
                    widget.position == DecorationPosition.foreground,
              ),
            )
            .first;
        double alpha() =>
            ((tester.widget<DecoratedBox>(paint).decoration as BoxDecoration)
                        .border!
                    as Border)
                .top
                .color
                .a;

        final bounds = tester.getRect(ring);
        expect(alpha(), 0);
        voice.updateAudio(speaking: true);
        await tester.pump();
        expect(alpha(), reduceMotion ? 1 : 0);
        await tester.pumpAndSettle();
        expect(alpha(), 1);
        expect(tester.getRect(ring), bounds);
        expect(tester.binding.hasScheduledFrame, isFalse);
        voice.updateAudio(speaking: true, muted: true); // Stale speaking event.
        await tester.pumpAndSettle();
        expect(alpha(), 0);
        expect(tester.getRect(ring), bounds);
      },
    );
  }

  testWidgets('stage participants are light and open a quick profile', (
    tester,
  ) async {
    final voice = _SpeakingVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => throw StateError('Unexpected call')),
          accessToken: () async => 'token',
        ),
      ),
    );
    voice.roomId = 'room-1';
    voice.joined = _room();
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StageSpeakers(
            voice: voice,
            room: _room(),
            currentUserId: 'listener',
          ),
        ),
      ),
    );

    expect(find.byType(Card), findsNothing);
    final hostName = find.byType(RoomHostName);
    expect(hostName, findsOneWidget);
    expect(
      find.descendant(of: hostName, matching: find.text('مريم')),
      findsOneWidget,
    );
    expect(find.text('Host'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('room-speaker-profile-host')));
    await tester.pumpAndSettle();

    expect(find.text('مريم'), findsNWidgets(2));
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stage adapts to narrow Arabic text without clipping speakers', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final voice = LiveVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => throw StateError('Unexpected call')),
          accessToken: () async => 'token',
        ),
      ),
    );
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SadaTheme.highContrastDark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: StageSpeakers(
              voice: voice,
              room: _room(),
              currentUserId: 'listener',
            ),
          ),
        ),
      ),
    );

    final host = find.byKey(const ValueKey('room-speaker-host'));
    final second = find.byKey(const ValueKey('room-speaker-speaker-2'));
    final third = find.byKey(const ValueKey('room-speaker-speaker-3'));
    expect(host, findsOneWidget);
    expect(second, findsOneWidget);
    expect(third, findsOneWidget);
    expect(
      tester.getTopLeft(host).dy,
      closeTo(tester.getTopLeft(second).dy, 1),
    );
    expect(
      tester.getTopLeft(third).dy,
      greaterThan(tester.getTopLeft(host).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'voice stage previews eight and keeps the remaining speakers reachable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final voice = LiveVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient(
              (_) async => throw StateError('Unexpected call'),
            ),
            accessToken: () async => 'token',
          ),
        ),
      );
      addTearDown(voice.dispose);
      final room = _room(extraSpeakers: 6);
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StageSpeakers(
                voice: voice,
                room: room,
                currentUserId: 'listener',
              ),
            ),
          ),
        ),
      );
      final eighth = find.byKey(const ValueKey('room-speaker-speaker-8'));
      final ninth = find.byKey(const ValueKey('room-speaker-speaker-9'));
      final host = find.byKey(const ValueKey('room-speaker-host'));
      final position = tester.getTopLeft(host);
      expect(eighth, findsOneWidget);
      expect(ninth, findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('room-toggle-speaker-preview')),
      );
      await tester.pumpAndSettle();
      expect(ninth, findsOneWidget);
      expect(tester.getTopLeft(host), position);
      expect(room.speakers, hasLength(10));

      await tester.tap(find.text('Show fewer speakers'));
      await tester.pumpAndSettle();
      expect(ninth, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (width, count, preview) in [
    (320.0, 8, 6),
    (320.0, 10, 6),
    (320.0, 12, 6),
    (390.0, 8, 8),
    (390.0, 10, 8),
    (390.0, 12, 8),
  ]) {
    testWidgets('stage $count seats at ${width}dp', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final voice = _SpeakingVoice(
        RoomApi(
          ApiClient(
            origin: Uri.https('rooms.test'),
            client: MockClient(
              (_) async => throw StateError('Unexpected call'),
            ),
            accessToken: () async => 'token',
          ),
        ),
      )..onlySpeaking = 'speaker-$count';
      final room = _room(extraSpeakers: count - 4);
      voice.roomId = room.room.id;
      voice.joined = room;
      addTearDown(voice.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: StageSpeakers(
                  voice: voice,
                  room: room,
                  currentUserId: 'listener',
                  onShowAll: () => showRoomStageRoster(
                    context: context,
                    voice: voice,
                    room: room,
                    currentUserId: 'listener',
                    imageOrigin: null,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final host = find.byKey(const ValueKey('room-speaker-host'));
      final last = find.byKey(ValueKey('room-speaker-speaker-$count'));
      final overflow = find.byKey(
        const ValueKey('room-toggle-speaker-preview'),
      );
      final active = find.byKey(const ValueKey('room-hidden-active-speaker'));
      final hostPosition = tester.getTopLeft(host);
      if (preview < count) {
        expect(last, findsNothing);
        expect(active, findsOneWidget);
        expect(find.textContaining('+${count - preview}'), findsOneWidget);
        voice.updateAudio(speaking: false);
        await tester.pumpAndSettle();
        expect(active, findsNothing);
        expect(tester.getTopLeft(host), hostPosition);
        await tester.tap(overflow);
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: find.byType(BottomSheet), matching: last),
          findsOneWidget,
        );
        expect(
          find.descendant(of: find.byType(BottomSheet), matching: overflow),
          findsNothing,
        );
      } else {
        expect(last, findsOneWidget);
        expect(overflow, findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('stage speaker layout remains scrollable in landscape', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 390);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final voice = LiveVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => throw StateError('Unexpected call')),
          accessToken: () async => 'token',
        ),
      ),
    );
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: StageSpeakers(
                voice: voice,
                room: _room(),
                currentUserId: 'listener',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('room-speaker-host')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('room-speaker-speaker-4')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text reduces speaker columns on wider windows', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final voice = LiveVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('rooms.test'),
          client: MockClient((_) async => throw StateError('Unexpected call')),
          accessToken: () async => 'token',
        ),
      ),
    );
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: StageSpeakers(
              voice: voice,
              room: _room(),
              currentUserId: 'listener',
            ),
          ),
        ),
      ),
    );

    final host = find.byKey(const ValueKey('room-speaker-host'));
    final second = find.byKey(const ValueKey('room-speaker-speaker-2'));
    final third = find.byKey(const ValueKey('room-speaker-speaker-3'));
    expect(
      tester.getTopLeft(host).dy,
      closeTo(tester.getTopLeft(second).dy, 1),
    );
    expect(
      tester.getTopLeft(third).dy,
      greaterThan(tester.getTopLeft(host).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo room stage does not force three columns at 200% text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final room = DemoRoom('english', 'English practice', 'en', 'Chadia', 12);
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ParticipantStage(
              room: room,
              session: RoomSession(room: room),
            ),
          ),
        ),
      ),
    );

    final first = find.text('Chadia');
    final second = find.text('Jilali');
    final third = find.text('Adam');
    expect(
      tester.getTopLeft(first).dy,
      closeTo(tester.getTopLeft(second).dy, 1),
    );
    expect(
      tester.getTopLeft(third).dy,
      greaterThan(tester.getTopLeft(first).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo room shows four speakers per row on a regular phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final room = DemoRoom('english', 'English practice', 'en', 'Chadia', 12);
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ParticipantStage(
              room: room,
              session: RoomSession(room: room),
            ),
          ),
        ),
      ),
    );

    final first = find.text('Chadia');
    final second = find.text('Jilali');
    final third = find.text('Adam');
    final fourth = find.text('Nora');
    final fifth = find.text('Imane');
    expect(
      tester.getTopLeft(first).dy,
      closeTo(tester.getTopLeft(second).dy, 1),
    );
    expect(
      tester.getTopLeft(second).dy,
      closeTo(tester.getTopLeft(third).dy, 1),
    );
    expect(
      tester.getTopLeft(fourth).dy,
      closeTo(tester.getTopLeft(first).dy, 1),
    );
    expect(
      tester.getTopLeft(fifth).dy,
      greaterThan(tester.getTopLeft(first).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
