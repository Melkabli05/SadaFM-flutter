import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _Publication extends Fake
    implements lk.LocalTrackPublication<lk.LocalAudioTrack> {}

class _Participant extends Fake implements lk.LocalParticipant {
  final _attributes = <String, String>{};
  final _listeners = ChangeNotifier();

  @override
  void addListener(VoidCallback listener) => _listeners.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _listeners.removeListener(listener);

  @override
  String get identity => 'speaker';
  @override
  bool get isSpeaking => false;
  @override
  bool get isMuted => false;
  @override
  UnmodifiableMapView<String, String> get attributes =>
      UnmodifiableMapView(_attributes);
  @override
  lk.ParticipantPermissions get permissions =>
      const lk.ParticipantPermissions(canPublish: true);
  bool enabled = false, denied = false;
  final capture = <bool>[];
  @override
  bool isMicrophoneEnabled() => enabled;
  @override
  Future<lk.LocalTrackPublication?> setMicrophoneEnabled(
    bool value, {
    lk.AudioCaptureOptions? audioCaptureOptions,
  }) async {
    capture.add(value);
    if (value && denied) throw StateError('DOMException, NotAllowedError');
    enabled = value;
    return value ? _Publication() : null;
  }
}

class _RemoteParticipant extends Fake implements lk.RemoteParticipant {
  _RemoteParticipant(
    this.identity,
    Map<String, String> attributes, {
    List<String> trackSids = const [],
  }) : _attributes = attributes,
       audioTrackPublications = trackSids
           .map(_RemoteAudioPublication.new)
           .toList();

  final _listeners = ChangeNotifier();

  @override
  void addListener(VoidCallback listener) => _listeners.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _listeners.removeListener(listener);

  @override
  final String identity;
  @override
  bool get isSpeaking => false;
  @override
  bool get isMuted => false;
  final Map<String, String> _attributes;
  @override
  UnmodifiableMapView<String, String> get attributes =>
      UnmodifiableMapView(_attributes);
  @override
  final List<lk.RemoteTrackPublication<lk.RemoteAudioTrack>>
  audioTrackPublications;
}

class _RemoteAudioPublication extends Fake
    implements lk.RemoteTrackPublication<lk.RemoteAudioTrack> {
  _RemoteAudioPublication(this.sid);

  @override
  final String sid;
  @override
  lk.TrackSource get source => lk.TrackSource.microphone;
  @override
  bool get subscribed => true;
}

class _Media extends Fake
    with lk.EventsEmittable<lk.RoomEvent>
    implements lk.Room {
  @override
  lk.ConnectionState connectionState = lk.ConnectionState.disconnected;
  @override
  final _Participant localParticipant = _Participant();
  final remoteMembers = <String, lk.RemoteParticipant>{};
  List<lk.Participant> activeSpeakerMembers = [];
  @override
  UnmodifiableListView<lk.Participant> get activeSpeakers =>
      UnmodifiableListView(activeSpeakerMembers);
  @override
  UnmodifiableMapView<String, lk.RemoteParticipant> get remoteParticipants =>
      UnmodifiableMapView(remoteMembers);
  @override
  Future<void> connect(
    String url,
    String token, {
    lk.ConnectOptions? connectOptions,
    lk.RoomOptions? roomOptions,
    lk.FastConnectOptions? fastConnectOptions,
  }) async {
    connectionState = lk.ConnectionState.connected;
  }

  @override
  Future<void> disconnect() async {
    connectionState = lk.ConnectionState.disconnected;
    localParticipant.enabled = false;
  }

  @override
  Future<bool> dispose() => events.dispose();
}

class _BluetoothPermission implements RoomBluetoothPermission {
  _BluetoothPermission(this.state);

  RoomBluetoothPermissionState state;
  int requests = 0;
  int statusChecks = 0;

  @override
  Future<RoomBluetoothPermissionState> request() async {
    requests++;
    return state;
  }

  @override
  Future<RoomBluetoothPermissionState> status() async {
    statusChecks++;
    return state;
  }
}

class _AudioOutput implements AudioOutputPreference {
  bool preferred = true;
  int calls = 0;

  @override
  bool get canSwitch => true;

  @override
  bool get speakerPreferred => preferred;

  @override
  Future<void> setSpeakerPreferred(bool value) async {
    calls++;
    preferred = value;
  }
}

void main() {
  late _Media media;
  late LiveVoice voice;
  late _BluetoothPermission bluetoothPermission;
  late _AudioOutput audioOutput;
  late List<bool> muteWrites;
  late bool hostMuted, rejectMute;
  late String role;
  late bool rejectKeepalive;
  late int keepaliveCalls;
  late int handRaiseCues;
  late bool rejectMicroInviteResponse, fullStage;
  late int microInviteResponseAttempts;
  late List<bool> microInviteResponses;
  late bool rejectMicroMicExtend;
  late int microMicExtendAttempts;
  late List<Map<String, dynamic>> networkModeRequests;
  Completer<void>? unmuteResponse;
  setUp(() async {
    media = _Media();
    bluetoothPermission = _BluetoothPermission(
      RoomBluetoothPermissionState.denied,
    );
    audioOutput = _AudioOutput();
    muteWrites = [];
    hostMuted = false;
    rejectMute = false;
    role = 'SPEAKER';
    rejectKeepalive = false;
    keepaliveCalls = 0;
    handRaiseCues = 0;
    rejectMicroInviteResponse = false;
    fullStage = false;
    microInviteResponseAttempts = 0;
    microInviteResponses = [];
    rejectMicroMicExtend = false;
    microMicExtendAttempts = 0;
    networkModeRequests = [];
    unmuteResponse = null;
    final client = MockClient((r) async {
      if (r.url.path.endsWith('/join')) {
        return http.Response(
          '{"mediaUrl":"wss://media.test","mediaToken":"test"}',
          200,
        );
      }
      if (r.url.path.endsWith('/self-mute')) {
        final mute = jsonDecode(r.body)['muted'] as bool;
        muteWrites.add(mute);
        if (mute && rejectMute) return http.Response('', 503);
        if (!mute && unmuteResponse != null) await unmuteResponse!.future;
        return http.Response('', 204);
      }
      if (r.url.path.endsWith('/keepalive')) {
        keepaliveCalls++;
        expect(r.method, 'POST');
        expect(r.headers['authorization'], 'Bearer token');
        expect(r.bodyBytes, isEmpty);
        if (rejectKeepalive) return http.Response('', 503);
        return http.Response('', 204);
      }
      if (r.url.path.endsWith('/stage/invite/respond')) {
        microInviteResponseAttempts++;
        expect(r.method, 'POST');
        expect(r.headers['authorization'], 'Bearer token');
        final response = jsonDecode(r.body) as Map<String, dynamic>;
        expect(response['id'], 'micro-invite');
        microInviteResponses.add(response['accept'] as bool);
        if (rejectMicroInviteResponse) return http.Response('', 503);
        if (response['accept'] == true) role = 'SPEAKER';
        return http.Response('', 204);
      }
      if (r.url.path.contains('/stage/micro-mic/extend/')) {
        microMicExtendAttempts++;
        expect(r.method, 'POST');
        expect(r.headers['authorization'], 'Bearer token');
        expect(r.bodyBytes, isEmpty);
        if (rejectMicroMicExtend) return http.Response('', 503);
        final target = r.url.path.split('/').last;
        final expiresAt = DateTime.now()
            .add(const Duration(seconds: 30))
            .millisecondsSinceEpoch
            .toString();
        if (target == 'speaker') {
          media.localParticipant._attributes['softExpiresAt'] = expiresAt;
        }
        return http.Response('', 204);
      }
      if (r.url.path.endsWith('/stage/network-mode')) {
        expect(r.method, 'POST');
        expect(r.headers['authorization'], 'Bearer token');
        networkModeRequests.add(Map<String, dynamic>.from(jsonDecode(r.body)));
        return http.Response('', 204);
      }
      if (r.url.path.endsWith('/snapshot')) {
        return http.Response(
          jsonEncode({
            'role': role,
            'isModerator': false,
            'room': {
              'id': 'r',
              'title': 'Practice',
              'hostId': role == 'HOST' ? 'speaker' : 'host',
              'targetLanguage': 'ar',
              'participantCount': role == 'HOST' ? 1 : 2,
              'maxStageSeats': fullStage ? 1 : 4,
            },
            'snapshot': {
              'hostMuted': [if (hostMuted) 'speaker'],
              'speakers': [
                if (fullStage) {'userId': 'host', 'displayName': 'Host'},
                if (role == 'HOST' || role == 'SPEAKER')
                  {'userId': 'speaker', 'displayName': 'Sam'},
                if (role == 'HOST') {'userId': 'guest', 'displayName': 'Guest'},
              ],
              'moderators': [],
              'pendingInvites': [],
              'handRaiseQueue': [],
              'engagement': {
                'serverNow': DateTime.now().millisecondsSinceEpoch,
              },
            },
          }),
          200,
        );
      }
      return http.Response('', 404);
    });
    voice = LiveVoice(
      RoomApi(
        ApiClient(
          origin: Uri.https('service.test'),
          client: client,
          accessToken: () async => 'token',
        ),
      ),
      createMedia: () => media,
      bluetoothPermission: bluetoothPermission,
      audioOutput: audioOutput,
      onStageHandRaised: () => handRaiseCues++,
    );
    await voice.connect('r');
  });
  tearDown(() => voice.dispose());

  test(
    'only new trusted hand raises cue a connected host, once per burst',
    () async {
      void emit({
        String participant = '',
        String room = 'r',
        String target = 'listener',
        String stamp = '2026-12-19T13:00:00Z',
        List<String> queue = const ['listener'],
      }) {
        media.events.streamCtrl.add(
          lk.DataReceivedEvent(
            participant: null,
            participantIdentity: participant,
            topic: 'room-events',
            data: utf8.encode(
              jsonEncode({
                'type': 'HAND_RAISED',
                'roomId': room,
                'targetUserId': target,
                'timestamp': stamp,
                'stage': {'handRaiseQueue': queue},
              }),
            ),
          ),
        );
      }

      Future<void> drain() => Future<void>.delayed(Duration.zero);
      emit();
      await drain();
      expect(handRaiseCues, 0, reason: 'speakers who are not hosts are silent');

      role = 'HOST';
      await voice.refresh();
      emit(participant: 'another-listener');
      emit(room: 'different-room');
      emit(target: 'speaker', queue: const ['speaker']);
      emit(queue: const []);
      emit(stamp: 'invalid');
      await drain();
      expect(handRaiseCues, 0);

      emit();
      emit();
      emit(stamp: '2026-12-19T13:00:01Z');
      await drain();
      expect(handRaiseCues, 1, reason: 'duplicates and rapid batches coalesce');
    },
  );

  test('Bluetooth denial does not block a muted room connection', () {
    expect(bluetoothPermission.requests, 1);
    expect(voice.bluetoothPermissionState, RoomBluetoothPermissionState.denied);
    expect(voice.connected, isTrue);
    expect(voice.micOn, isFalse);
  });

  test('Bluetooth access can be retried after a user denial', () async {
    bluetoothPermission.state = RoomBluetoothPermissionState.granted;

    await voice.retryBluetoothPermission();

    expect(bluetoothPermission.requests, 2);
    expect(
      voice.bluetoothPermissionState,
      RoomBluetoothPermissionState.granted,
    );
    expect(audioOutput.calls, 1);
  });

  test(
    'Bluetooth access is refreshed when the app returns from settings',
    () async {
      bluetoothPermission.state = RoomBluetoothPermissionState.granted;

      await voice.refreshBluetoothPermission();

      expect(bluetoothPermission.statusChecks, 1);
      expect(
        voice.bluetoothPermissionState,
        RoomBluetoothPermissionState.granted,
      );
      expect(audioOutput.calls, 1);
    },
  );

  test(
    'only validated reactions for the active room render as temporary bursts',
    () async {
      void emit(
        String roomId,
        List<Map<String, String>> bursts, {
        String sender = '',
      }) {
        media.events.streamCtrl.add(
          lk.DataReceivedEvent(
            participant: null,
            participantIdentity: sender,
            topic: 'room-events',
            data: utf8.encode(
              jsonEncode({
                'type': 'REACTIONS',
                'roomId': roomId,
                'reactions': bursts,
              }),
            ),
          ),
        );
      }

      emit('another-room', [
        {'userId': 'host', 'reaction': 'HEART'},
      ]);
      emit('r', [
        {'userId': 'attacker', 'reaction': 'HEART'},
      ], sender: 'untrusted-participant');
      emit('r', [
        {'userId': 'host', 'reaction': 'CLAP'},
        {'userId': 'speaker', 'reaction': 'FIRE'},
        {'userId': 'guest', 'reaction': 'NOT_SUPPORTED'},
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        voice.reactionBursts
            .map((burst) => (burst.userId, burst.emoji))
            .toList(),
        [('host', '👏'), ('speaker', '🔥')],
      );
    },
  );

  test(
    'host idle warning is room-scoped and keepalive can be retried',
    () async {
      role = 'HOST';
      await voice.refresh();

      void emit(String roomId, String targetUserId, {String sender = ''}) {
        media.events.streamCtrl.add(
          lk.DataReceivedEvent(
            participant: null,
            participantIdentity: sender,
            topic: 'room-events',
            data: utf8.encode(
              jsonEncode({
                'type': 'ROOM_IDLE_WARNING',
                'roomId': roomId,
                'targetUserId': targetUserId,
              }),
            ),
          ),
        );
      }

      emit('another-room', 'speaker');
      emit('r', 'speaker', sender: 'untrusted-participant');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(voice.soloRoomIdleWarningTargetUserId, isNull);

      emit('r', 'speaker');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(voice.soloRoomIdleWarningTargetUserId, 'speaker');

      rejectKeepalive = true;
      expect(await voice.keepSoloRoomAlive('speaker'), isFalse);
      expect(voice.error, isA<ApiFailure>());
      expect(voice.soloRoomIdleWarningTargetUserId, 'speaker');

      rejectKeepalive = false;
      expect(await voice.keepSoloRoomAlive('speaker'), isTrue);
      expect(voice.soloRoomIdleWarningTargetUserId, isNull);
      expect(keepaliveCalls, 2);
      expect(await voice.keepSoloRoomAlive('speaker'), isFalse);
    },
  );

  test('targeted Micro-Mic invitation is validated and its response can be retried', () async {
    role = 'LISTENER';
    await voice.refresh();

    void emit(
      String roomId,
      String targetUserId, {
      String sender = '',
      String inviteId = 'micro-invite',
    }) {
      media.events.streamCtrl.add(
        lk.DataReceivedEvent(
          participant: null,
          participantIdentity: sender,
          topic: 'room-events',
          data: utf8.encode(
            jsonEncode({
              'type': 'MIC_INVITE',
              'roomId': roomId,
              'targetUserId': targetUserId,
              'engagement': {
                'invite': {
                  'id': inviteId,
                  'inviterId': 'host',
                  'expiresAt': DateTime.now()
                      .add(const Duration(minutes: 1))
                      .toIso8601String(),
                  'note': 'Your turn',
                },
              },
            }),
          ),
        ),
      );
    }

    emit('other-room', 'speaker');
    emit('r', 'guest');
    emit('r', 'speaker', sender: 'untrusted-participant');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(voice.microMicInvite, isNull);

    emit('r', 'speaker');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(voice.microMicInvite?.id, 'micro-invite');
    expect(voice.microMicInvite?.note, 'Your turn');

    expect(
      await voice.respondToMicroMicInvite(true, expectedInviteId: 'old-invite'),
      isFalse,
    );
    expect(microInviteResponseAttempts, 0);
    rejectMicroInviteResponse = true;
    expect(await voice.respondToMicroMicInvite(true), isFalse);
    expect(voice.microMicInvite?.id, 'micro-invite');

    rejectMicroInviteResponse = false;
    expect(await voice.respondToMicroMicInvite(true), isTrue);
    expect(microInviteResponseAttempts, 2);
    expect(microInviteResponses, [true, true]);
    expect(voice.microMicInvite, isNull);
    expect(voice.joined?.role, 'SPEAKER');
  });

  test('Micro-Mic countdown rounds up while the invitation is valid', () {
    final now = DateTime.utc(2026, 12, 22);
    final invite = MicroMicInvite(
      id: 'micro-invite',
      inviterId: 'host',
      expiresAt: now.add(const Duration(milliseconds: 1250)),
    );
    expect(invite.secondsRemaining(now), 2);
    expect(
      invite.secondsRemaining(now.add(const Duration(milliseconds: 250))),
      1,
    );
    expect(
      invite.secondsRemaining(now.add(const Duration(microseconds: 1249999))),
      1,
    );
    expect(
      invite.secondsRemaining(now.add(const Duration(milliseconds: 1250))),
      0,
    );
    expect(invite.secondsRemaining(now.add(const Duration(seconds: 2))), 0);
  });

  testWidgets('a full stage keeps invitation details and Pass available', (
    tester,
  ) async {
    role = 'LISTENER';
    fullStage = true;
    await voice.refresh();
    voice.microMicInvite = MicroMicInvite(
      id: 'micro-invite',
      inviterId: 'host',
      expiresAt: DateTime.now().add(const Duration(minutes: 1)),
    );
    expect(voice.joined?.hasSeat, isFalse);
    expect(await voice.respondToMicroMicInvite(true), isFalse);
    expect(microInviteResponseAttempts, 0);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: MicroMicInvitePrompt(voice: voice)),
      ),
    );
    expect(find.text('Stage is full'), findsOneWidget);
    final accept = find.widgetWithText(FilledButton, 'Accept');
    expect(tester.widget<FilledButton>(accept).onPressed, isNull);
    await tester.tap(
      find.byKey(const ValueKey('room-micro-mic-invite-details')),
    );
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Stage is full')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Pass')),
      findsOneWidget,
    );
    await tester.tap(find.descendant(of: sheet, matching: find.text('Close')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pass'));
    await tester.pumpAndSettle();
    expect(microInviteResponseAttempts, 1);
    expect(microInviteResponses, [false]);
    expect(voice.microMicInvite, isNull);
    expect(voice.joined?.role, 'LISTENER');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Micro-Mic invitation actions fit an Arabic RTL phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    role = 'LISTENER';
    await voice.refresh();
    voice.microMicInvite = MicroMicInvite(
      id: 'micro-invite',
      inviterId: 'host',
      expiresAt: DateTime.now().add(const Duration(minutes: 1)),
      note: 'Your turn',
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(body: MicroMicInvitePrompt(voice: voice)),
      ),
    );
    await tester.pumpAndSettle();
    final inviteTitle = find.text('تمت دعوتك للتحدث لفترة قصيرة.');
    expect(inviteTitle, findsOneWidget);
    expect(find.textContaining('تنتهي صلاحية الدعوة خلال'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(inviteTitle).flagsCollection.isLiveRegion,
      isTrue,
    );
    expect(find.text('قبول'), findsOneWidget);
    expect(find.text('اعتذار'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('قبول'));
    await tester.pumpAndSettle();
    expect(microInviteResponseAttempts, 1);
    expect(voice.microMicInvite, isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets(
    'expired Micro-Mic invitation cannot accept and clears its notice',
    (tester) async {
      role = 'LISTENER';
      await voice.refresh();
      voice.microMicInvite = MicroMicInvite(
        id: 'expired',
        inviterId: 'host',
        expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: MicroMicInvitePrompt(voice: voice)),
        ),
      );
      final accept = find.widgetWithText(FilledButton, 'Accept');
      expect(tester.widget<FilledButton>(accept).onPressed, isNull);
      expect(await voice.respondToMicroMicInvite(true), isFalse);
      expect(microInviteResponseAttempts, 0);
      voice.microMicInvite = null;
      await voice.refresh();
      await tester.pump();
      expect(accept, findsNothing);
      expect(find.text('Micro-Mic invitation expired.'), findsOneWidget);
      expect(voice.joined?.role, 'LISTENER');
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('Micro-Mic invitation expired.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test('a Micro-Mic speaker can extend their server timed seat', () async {
    role = 'SPEAKER';
    media.localParticipant._attributes['seatMode'] = 'MICRO_MIC';
    media.localParticipant._attributes['softExpiresAt'] = DateTime.now()
        .add(const Duration(milliseconds: 500))
        .millisecondsSinceEpoch
        .toString();
    await voice.refresh();
    expect(voice.isMicroMicSeat('speaker'), isTrue);
    expect(voice.microMicSecondsRemaining('speaker'), greaterThan(0));
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(voice.microMicSecondsRemaining('speaker'), 0);

    rejectMicroMicExtend = true;
    expect(await voice.extendMicroMic('speaker'), isFalse);

    rejectMicroMicExtend = false;
    expect(await voice.extendMicroMic('speaker'), isTrue);
    expect(microMicExtendAttempts, 2);
    expect(voice.microMicSecondsRemaining('speaker'), greaterThan(20));
  });

  test(
    'poor local connection prunes secondary audio and restores on recovery',
    () async {
      final remoteParticipants = [
        _RemoteParticipant('one', const {}, trackSids: ['TR_1']),
        _RemoteParticipant('two', const {}, trackSids: ['TR_2']),
        _RemoteParticipant('three', const {}, trackSids: ['TR_3']),
        _RemoteParticipant('four', const {}, trackSids: ['TR_4']),
      ];
      for (final participant in remoteParticipants) {
        media.remoteMembers[participant.identity] = participant;
      }
      media.activeSpeakerMembers = [remoteParticipants[2]];

      void emit(
        lk.Participant participant,
        lk.ConnectionQuality connectionQuality,
      ) {
        media.events.streamCtrl.add(
          lk.ParticipantConnectionQualityUpdatedEvent(
            participant: participant,
            connectionQuality: connectionQuality,
          ),
        );
      }

      emit(remoteParticipants.first, lk.ConnectionQuality.poor);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(networkModeRequests, isEmpty);

      emit(media.localParticipant, lk.ConnectionQuality.poor);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(networkModeRequests, [
        {
          'mode': 'LOW_BANDWIDTH',
          'secondaryTrackSidsToDrop': ['TR_4'],
          'primaryTrackSidsToKeep': ['TR_1', 'TR_2', 'TR_3'],
        },
      ]);

      emit(media.localParticipant, lk.ConnectionQuality.poor);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(networkModeRequests.length, 1);

      emit(media.localParticipant, lk.ConnectionQuality.good);
      await Future<void>.delayed(const Duration(milliseconds: 3100));
      expect(networkModeRequests, [
        {
          'mode': 'LOW_BANDWIDTH',
          'secondaryTrackSidsToDrop': ['TR_4'],
          'primaryTrackSidsToKeep': ['TR_1', 'TR_2', 'TR_3'],
        },
        {
          'mode': 'OPTIMAL',
          'secondaryTrackSidsToDrop': <String>[],
          'primaryTrackSidsToKeep': <String>[],
        },
      ]);
    },
  );

  testWidgets(
    'a host can extend a Micro-Mic speaker from a compact Arabic RTL menu',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 720);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      role = 'HOST';
      media.remoteMembers['guest'] = _RemoteParticipant('guest', {
        'seatMode': 'MICRO_MIC',
      });
      await voice.refresh();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: StageSpeakers(
              voice: voice,
              room: voice.joined!,
              currentUserId: 'speaker',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(voice.joined?.role, 'HOST');
      expect(
        voice.joined?.speakers.map((speaker) => speaker.id),
        contains('guest'),
      );
      expect(voice.joined?.canModerate('speaker', 'guest'), isTrue);
      expect(voice.isMicroMicSeat('guest'), isTrue);
      await tester.tap(
        find.byKey(const ValueKey('room-speaker-profile-guest')),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('إدارة Guest'), findsOneWidget);

      await tester.tap(find.byTooltip('إدارة Guest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تمديد الميكروفون المصغر 30 ثانية'));
      await tester.pumpAndSettle();
      expect(microMicExtendAttempts, 1);
      expect(find.text('تم تمديد وقت التحدث.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'joins muted and can stop local capture immediately while offline',
    () async {
      expect(media.localParticipant.capture, isEmpty);
      await voice.microphone(true);
      expect(voice.micOn, isTrue);
      media.connectionState = lk.ConnectionState.reconnecting;
      await voice.microphone(false);
      expect(voice.micOn, isFalse);
      expect(muteWrites, [false]);
      media.connectionState = lk.ConnectionState.connected;
      await voice.refresh();
      expect(muteWrites, [false, true]);
      expect(media.localParticipant.capture, [true, false]);
    },
  );

  test(
    'native denial reconciles server mute without opening the microphone',
    () async {
      media.localParticipant.denied = true;
      await voice.microphone(true);
      expect(voice.micOn, isFalse);
      expect(voice.error, MicrophoneFailure.permissionDenied);
      expect(muteWrites, [false, true]);
    },
  );

  test(
    'withdrawing unmute while waiting for the server prevents capture',
    () async {
      unmuteResponse = Completer<void>();
      final attempt = voice.microphone(true);
      await Future<void>.delayed(Duration.zero);
      await voice.microphone(false);
      unmuteResponse!.complete();
      await attempt;
      expect(voice.micOn, isFalse);
      expect(media.localParticipant.capture, isNot(contains(true)));
      expect(muteWrites.last, isTrue);
    },
  );

  test('reconnect before an unmute response never starts capture', () async {
    unmuteResponse = Completer<void>();
    final attempt = voice.microphone(true);
    await Future<void>.delayed(Duration.zero);
    media.connectionState = lk.ConnectionState.reconnecting;
    media.events.streamCtrl.add(const lk.RoomReconnectingEvent());
    await Future<void>.delayed(Duration.zero);
    media.connectionState = lk.ConnectionState.connected;
    media.events.streamCtrl.add(const lk.RoomReconnectedEvent());
    await Future<void>.delayed(Duration.zero);
    unmuteResponse!.complete();
    await attempt;
    expect(voice.micOn, isFalse);
    expect(media.localParticipant.capture, isNot(contains(true)));
    expect(muteWrites.last, isTrue);
  });

  test(
    'host mute stops capture and restoring permission leaves it off',
    () async {
      await voice.microphone(true);
      hostMuted = true;
      await voice.refresh();
      expect(voice.micOn, isFalse);
      hostMuted = false;
      await voice.refresh();
      expect(media.localParticipant.capture, [true, false]);
    },
  );
  test(
    'a failed mute write keeps capture off until a successful resync',
    () async {
      await voice.microphone(true);
      rejectMute = true;
      await voice.microphone(false);
      expect(voice.micOn, isFalse);
      expect(voice.fresh, isFalse);
      expect(voice.error, isA<ApiFailure>());
      rejectMute = false;
      await voice.refresh();
      expect(voice.fresh, isTrue);
      expect(muteWrites, [false, true, true]);
      expect(media.localParticipant.capture, [true, false]);
    },
  );
}
