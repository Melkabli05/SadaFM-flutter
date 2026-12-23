import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/platform/room_audio_gate.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/engagements/data/engagement_api.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

final liveVoiceProvider = Provider.autoDispose((ref) {
  final session = LiveVoice(
    RoomApi(ref.watch(roomClientProvider)),
    bluetoothPermission: const AndroidRoomBluetoothPermission(),
    audioGate: ref.watch(roomAudioGateProvider),
    prepareRoomAudio: releaseVoiceNotesForRoom,
    startPlayback: startRoomPlayback,
    stopPlayback: stopRoomPlayback,
    onStageHandRaised: () {
      if (!ref.mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final prefs = ref.read(accountPreferencesProvider);
      if (prefs.isLoading) return;
      final confirmed = prefs.asData?.value;
      unawaited(
        playStageHandRaiseFeedback(
          sound: confirmed?.stageHandRaiseSound == true,
          vibration: confirmed?.stageHandRaiseVibration == true,
        ),
      );
    },
  );
  ref.onDispose(session.dispose);
  return session;
});

/// Local system feedback only. It never publishes or changes the room audio.
Future<void> playStageHandRaiseFeedback({
  required bool sound,
  required bool vibration,
}) async {
  Future<void> optional(Future<void> Function() play) async {
    try {
      await play();
    } on PlatformException {
      // The stage request remains visible if the device cannot play it.
    } on MissingPluginException {
      // No local feedback is available on this platform.
    }
  }

  await Future.wait([
    if (sound) optional(() => SystemSound.play(SystemSoundType.click)),
    if (vibration) optional(HapticFeedback.lightImpact),
  ]);
}

abstract interface class AudioOutputPreference {
  bool get canSwitch;
  bool get speakerPreferred;
  Future<void> setSpeakerPreferred(bool preferred);
}

class LiveKitAudioOutputPreference implements AudioOutputPreference {
  const LiveKitAudioOutputPreference();

  lk.AudioManager get _manager => lk.AudioManager.instance;

  @override
  bool get canSwitch => _manager.canSwitchSpeakerphone;

  @override
  bool get speakerPreferred => _manager.isSpeakerOutputPreferred;

  @override
  Future<void> setSpeakerPreferred(bool preferred) =>
      _manager.setSpeakerOutputPreferred(preferred, force: false);
}

typedef CompletedRoomSummary = ({String title, Duration elapsed});

enum MicrophoneFailure { permissionDenied, unavailable }

const _roomReactionEmojis = <String, String>{
  'THUMBS_UP': '👍',
  'HEART': '❤️',
  'LAUGH': '😂',
  'CLAP': '👏',
  'FIRE': '🔥',
  'PARTY': '🎉',
  'SMILE': '😊',
  'SPARKLES': '✨',
  'WOW': '😮',
  'THANKS': '🙏',
};

class RoomReactionBurst {
  const RoomReactionBurst(this.id, this.userId, this.reaction, this.emoji);
  final int id;
  final String userId, reaction, emoji;
}

class MicroMicInvite {
  const MicroMicInvite({
    required this.id,
    required this.inviterId,
    required this.expiresAt,
    this.note,
  });

  final String id;
  final String inviterId;
  final DateTime expiresAt;
  final String? note;

  /// Round up so the UI never announces expiry during the last valid second.
  int secondsRemaining(DateTime now) =>
      (expiresAt.difference(now).inMicroseconds /
              Duration.microsecondsPerSecond)
          .ceil()
          .clamp(0, 3600);
}

class LiveVoice extends ChangeNotifier {
  LiveVoice(
    this.api, {
    lk.Room Function()? createMedia,
    AudioOutputPreference? audioOutput,
    RoomBluetoothPermission? bluetoothPermission,
    this._onStageHandRaised,
    this._audioGate,
    this._prepareRoomAudio,
    this._startPlayback,
    this._stopPlayback,
  }) : _createMedia = createMedia ?? lk.Room.new,
       _audioOutput = audioOutput ?? const LiveKitAudioOutputPreference(),
       _bluetoothPermission =
           bluetoothPermission ?? const NoopRoomBluetoothPermission();
  final RoomAudioGate? _audioGate;
  final Future<void> Function()? _prepareRoomAudio;
  final Future<void> Function()? _startPlayback, _stopPlayback;
  Future<void>? _preparingAudio, _connectingMedia;
  bool _ownsAudio = false;
  Future<void>? _releasingMedia;
  Object? _mediaReleaseFailure;
  final VoidCallback? _onStageHandRaised;
  final _handRaiseCueCooldown = Stopwatch();
  DateTime? _lastHandRaiseEvent;
  final lk.Room Function() _createMedia;
  final AudioOutputPreference _audioOutput;
  final RoomBluetoothPermission _bluetoothPermission;
  final RoomApi api;
  lk.Room? _media;
  lk.EventsListener<lk.RoomEvent>? _events;
  Timer? _timer,
      _reactionExpiry,
      _microMicInviteExpiry,
      _seatCountdown,
      _networkModeTimer;
  Timer? _activityPacingTimer;
  (String, String)? _pacedActivity;
  (String, int)? _attemptedDeadline;
  int _nextReactionId = 0;
  int _serverClockOffsetMillis = 0;
  bool _closed = false, _fetching = false, _refreshAgain = false;
  bool _sendingNetworkMode = false;
  bool busy = false, fresh = false;
  bool audioOutputBusy = false;
  Object? audioOutputError;
  RoomBluetoothPermissionState bluetoothPermissionState =
      RoomBluetoothPermissionState.notRequested;
  bool bluetoothPermissionBusy = false;
  DateTime? _lastNetworkModeAttempt;
  String _reportedNetworkMode = 'OPTIMAL';
  String? _pendingNetworkMode;
  int _micIntent = 0;
  bool _pendingMute = false, _unmuteInFlight = false;
  Object? error;
  String? roomId;
  ({String roomId, bool ended})? unavailableRoom;
  String? soloRoomIdleWarningTargetUserId;
  MicroMicInvite? microMicInvite;
  JoinedRoom? joined;
  // Scoped to this account's LiveVoice instance. Never written to disk.
  final _roomElapsed = Stopwatch();
  CompletedRoomSummary? _lastRoomSummary;
  CompletedRoomSummary? get lastRoomSummary => _lastRoomSummary;

  void dismissLastRoomSummary() {
    _lastRoomSummary = null;
    notifyListeners();
  }

  void _finishRoomSummary({required bool completed}) {
    final title = joined?.room.title;
    final elapsed = _roomElapsed.elapsed;
    if (completed &&
        title != null &&
        title.isNotEmpty &&
        elapsed > Duration.zero) {
      _lastRoomSummary = (title: title, elapsed: elapsed);
    }
    _roomElapsed
      ..stop()
      ..reset();
  }

  List<RoomReactionBurst> reactionBursts = [];
  String draft = '';
  List<RoomCommentMention> draftMentions = [];
  RoomMessage? draftReplyTo;
  ({
    String roomId,
    String activityId,
    String? prompt,
    String? turnUserId,
    int? turn,
  })?
  activityDraftKey;
  String activityDraft = '';

  void clearActivityDraft() {
    activityDraftKey = null;
    activityDraft = '';
  }

  bool get connected => _media?.connectionState == lk.ConnectionState.connected;
  bool get reconnecting =>
      _media?.connectionState == lk.ConnectionState.reconnecting;
  bool get refreshing => _fetching;
  bool get micOn => _media?.localParticipant?.isMicrophoneEnabled() ?? false;
  bool get canSwitchAudioOutput => _audioOutput.canSwitch;
  bool get speakerOutputPreferred => _audioOutput.speakerPreferred;
  bool get mayPublish {
    final permission = _media?.localParticipant?.permissions;
    return permission != null &&
        permission.canPublish &&
        (permission.canPublishSources.isEmpty ||
            permission.canPublishSources.any(
              (source) => source.name == 'MICROPHONE',
            ));
  }

  @override
  void notifyListeners() {
    if (!_closed) super.notifyListeners();
  }

  Future<bool> setSpeakerOutputPreferred(bool preferred) async {
    if (!canSwitchAudioOutput || audioOutputBusy) return false;
    if (speakerOutputPreferred == preferred) return true;

    return _applySpeakerOutputPreference(preferred);
  }

  Future<bool> _applySpeakerOutputPreference(bool preferred) async {
    audioOutputBusy = true;
    audioOutputError = null;
    notifyListeners();
    try {
      await _audioOutput.setSpeakerPreferred(preferred);
      return true;
    } catch (error) {
      audioOutputError = error;
      return false;
    } finally {
      audioOutputBusy = false;
      notifyListeners();
    }
  }

  Future<void> _requestBluetoothPermission() async {
    bluetoothPermissionBusy = true;
    notifyListeners();
    try {
      bluetoothPermissionState = await _bluetoothPermission.request();
      if (bluetoothPermissionState == RoomBluetoothPermissionState.granted) {
        await _reapplySpeakerOutputPreference();
      }
    } catch (_) {
      bluetoothPermissionState = RoomBluetoothPermissionState.failed;
    } finally {
      bluetoothPermissionBusy = false;
      notifyListeners();
    }
  }

  Future<void> retryBluetoothPermission() async {
    if (busy || bluetoothPermissionBusy) return;
    await _requestBluetoothPermission();
  }

  Future<void> refreshBluetoothPermission() async {
    if (bluetoothPermissionBusy ||
        !{
          RoomBluetoothPermissionState.denied,
          RoomBluetoothPermissionState.permanentlyDenied,
          RoomBluetoothPermissionState.failed,
        }.contains(bluetoothPermissionState)) {
      return;
    }
    try {
      final previous = bluetoothPermissionState;
      bluetoothPermissionState = await _bluetoothPermission.status();
      notifyListeners();
      if (previous != RoomBluetoothPermissionState.granted &&
          bluetoothPermissionState == RoomBluetoothPermissionState.granted) {
        await _reapplySpeakerOutputPreference();
      }
    } catch (_) {
      bluetoothPermissionState = RoomBluetoothPermissionState.failed;
      notifyListeners();
    }
  }

  Future<void> _reapplySpeakerOutputPreference() async {
    if (!connected || !canSwitchAudioOutput || audioOutputBusy) return;
    await _applySpeakerOutputPreference(speakerOutputPreferred);
  }

  Future<void> connect(String id) async {
    if (_closed ||
        busy ||
        (roomId != null && roomId != id) ||
        connected ||
        reconnecting) {
      return;
    }
    final previousRoomId = roomId;
    busy = true;
    error = null;
    unavailableRoom = null;
    if (roomId != id) {
      soloRoomIdleWarningTargetUserId = null;
      _serverClockOffsetMillis = 0;
      bluetoothPermissionState = RoomBluetoothPermissionState.notRequested;
    }
    roomId = id;
    fresh = false;
    notifyListeners();
    var joinRequested = false;
    try {
      await _releaseMedia();
      if (_closed) return;
      await _prepareAudio();
      if (_closed) return;
      await _requestBluetoothPermission();
      if (_closed) return;
      joinRequested = true;
      final response = (await api.join(id)).data as Map<String, dynamic>;
      if (_closed) return;
      await _connectMedia(response);
    } catch (e) {
      error = e;
      if (!joinRequested) roomId = previousRoomId;
      if (joinRequested && e is ApiFailure && [403, 404].contains(e.status)) {
        final ended = _isClosedRoom(e);
        unavailableRoom = (roomId: id, ended: ended);
        _finishRoomSummary(completed: ended);
        roomId = null;
        joined = null;
        soloRoomIdleWarningTargetUserId = null;
        _pendingMute = false;
        draft = '';
        draftMentions = [];
        draftReplyTo = null;
        clearActivityDraft();
      }
      try {
        await _releaseMedia();
      } catch (_) {
        // A failed native teardown keeps the shared audio lease reserved.
      }
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> create({
    required String title,
    required String topic,
    required String targetLanguage,
    required String nativeLanguage,
    required int maxStageSeats,
  }) async {
    if (_closed || busy || roomId != null) return null;
    busy = true;
    error = null;
    _serverClockOffsetMillis = 0;
    notifyListeners();
    try {
      await _prepareAudio();
      if (_closed) return null;
      final result = await api.create(
        title: title,
        topic: topic,
        targetLanguage: targetLanguage,
        nativeLanguage: nativeLanguage,
        maxStageSeats: maxStageSeats,
      );
      if (_closed) return null;
      final grant = result.data as Map<String, dynamic>;
      roomId = grant['room']['id'] as String;
      await _connectMedia(grant);
    } catch (e) {
      error = e;
      try {
        await _releaseMedia();
      } catch (_) {
        // A failed native teardown keeps the shared audio lease reserved.
      }
      if (roomId == null) rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
    return roomId;
  }

  Future<void> _prepareAudio() async {
    _audioGate?.reserve(this);
    _ownsAudio = true;
    final preparation = _startRoomAudio();
    _preparingAudio = preparation;
    try {
      await preparation;
    } finally {
      _preparingAudio = null;
    }
  }

  Future<void> _startRoomAudio() async {
    await _prepareRoomAudio?.call();
    if (!_closed) await _startPlayback?.call();
  }

  Future<void> _connectMedia(Map<String, dynamic> response) async {
    final uri = Uri.parse(response['mediaUrl'] as String);
    if (uri.scheme != 'wss' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      throw const FormatException('Invalid media endpoint');
    }
    final media = _createMedia();
    _media = media;
    _events = media.createListener()
      ..on<lk.RoomReconnectingEvent>((_) {
        _roomElapsed.stop();
        fresh = false;
        if (micOn || _unmuteInFlight) unawaited(_stopMicrophone());
        notifyListeners();
      })
      ..on<lk.RoomReconnectedEvent>((_) {
        unawaited(refresh());
      })
      ..on<lk.RoomDisconnectedEvent>((_) {
        _roomElapsed.stop();
        fresh = false;
        if (micOn || _unmuteInFlight) {
          _micIntent++;
          _pendingMute = true;
        }
        // A terminal disconnect is no longer a playback session. Retain the
        // room ID for explicit reconnect; never leave the notification alive.
        unawaited(
          _releaseMedia().catchError((Object e) {
            error = e;
            notifyListeners();
          }),
        );
        notifyListeners();
      })
      ..on<lk.ParticipantPermissionsUpdatedEvent>((_) {
        if (!mayPublish && (micOn || _unmuteInFlight)) {
          unawaited(microphone(false));
        }
        _scheduleRefresh();
      })
      ..on<lk.ParticipantAttributesChanged>((_) {
        _refreshSeatCountdown();
        notifyListeners();
      })
      ..on<lk.ParticipantConnectionQualityUpdatedEvent>((event) {
        if (event.participant.identity != media.localParticipant?.identity) {
          return;
        }
        final nextMode = switch (event.connectionQuality) {
          lk.ConnectionQuality.poor ||
          lk.ConnectionQuality.lost => 'LOW_BANDWIDTH',
          lk.ConnectionQuality.good ||
          lk.ConnectionQuality.excellent => 'OPTIMAL',
          lk.ConnectionQuality.unknown => null,
        };
        if (nextMode != null) _queueNetworkMode(nextMode);
      })
      ..on<lk.DataReceivedEvent>((event) {
        if (event.participantIdentity.isNotEmpty) return;
        if (event.topic == 'room-events') {
          _handleRoomEvent(event.data);
        } else if (event.topic == 'room-chat') {
          _scheduleRefresh();
        }
      });
    final connecting = media.connect(
      uri.toString(),
      response['mediaToken'] as String,
    );
    _connectingMedia = connecting;
    try {
      await connecting;
    } finally {
      _connectingMedia = null;
    }
    if (!_closed && media == _media) await refresh();
  }

  void _handleRoomEvent(List<int> data) {
    Object? payload;
    try {
      payload = jsonDecode(utf8.decode(data));
    } on FormatException {
      _scheduleRefresh();
      return;
    }
    if (payload is! Map<String, dynamic>) {
      _scheduleRefresh();
      return;
    }
    if (payload['roomId'] != roomId) return;

    switch (payload['type']) {
      case 'MIC_INVITE':
        _handleMicroMicInvite(payload);
        return;
      case 'ROOM_IDLE_WARNING':
        _handleRoomIdleWarning(payload);
        return;
      case 'HAND_RAISED':
        _handleStageHandRaise(payload);
        _scheduleRefresh();
        return;
      case 'REACTIONS':
        _handleRoomReactions(payload);
        return;
      default:
        _scheduleRefresh();
        return;
    }
  }

  void _handleStageHandRaise(Map<String, dynamic> event) {
    final feedback = _onStageHandRaised;
    final hostId = _media?.localParticipant?.identity;
    final current = joined;
    final target = event['targetUserId'];
    final stage = event['stage'];
    final queue = stage is Map ? stage['handRaiseQueue'] : null;
    final wireTime = event['timestamp'];
    final timestamp = wireTime is String ? DateTime.tryParse(wireTime) : null;
    final lastEvent = _lastHandRaiseEvent;
    if (feedback == null ||
        !connected ||
        !fresh ||
        current?.role != 'HOST' ||
        hostId == null ||
        current?.hostId != hostId ||
        target is! String ||
        target.isEmpty ||
        target == hostId ||
        queue is! List ||
        !queue.contains(target) ||
        timestamp == null ||
        lastEvent != null && !timestamp.isAfter(lastEvent)) {
      return;
    }
    _lastHandRaiseEvent = timestamp;
    // One subdued cue for a burst. Nothing is queued or replayed later.
    if (_handRaiseCueCooldown.isRunning &&
        _handRaiseCueCooldown.elapsed < const Duration(seconds: 2)) {
      return;
    }
    _handRaiseCueCooldown
      ..reset()
      ..start();
    feedback();
  }

  void _handleMicroMicInvite(Map<String, dynamic> event) {
    final targetUserId = event['targetUserId'];
    final localParticipant = _media?.localParticipant;
    final engagement = event['engagement'];
    final invitePayload = engagement is Map<String, dynamic>
        ? engagement['invite']
        : null;
    if (targetUserId != localParticipant?.identity ||
        (joined != null && joined!.role != 'LISTENER') ||
        invitePayload is! Map<String, dynamic>) {
      return;
    }

    final inviteId = invitePayload['id'];
    final inviterId = invitePayload['inviterId'];
    final expiryValue = invitePayload['expiresAt'];
    if (inviteId is! String || inviterId is! String || expiryValue is! String) {
      return;
    }
    final expiresAt = DateTime.tryParse(expiryValue);
    if (expiresAt == null || !expiresAt.isAfter(DateTime.now())) return;

    final note = invitePayload['note'];
    _microMicInviteExpiry?.cancel();
    microMicInvite = MicroMicInvite(
      id: inviteId,
      inviterId: inviterId,
      expiresAt: expiresAt,
      note: note is String && note.trim().isNotEmpty ? note.trim() : null,
    );
    _microMicInviteExpiry = Timer(expiresAt.difference(DateTime.now()), () {
      microMicInvite = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void _handleRoomIdleWarning(Map<String, dynamic> event) {
    final targetUserId = event['targetUserId'];
    if (targetUserId is! String ||
        targetUserId.isEmpty ||
        soloRoomIdleWarningTargetUserId == targetUserId) {
      return;
    }
    soloRoomIdleWarningTargetUserId = targetUserId;
    notifyListeners();
  }

  void _handleRoomReactions(Map<String, dynamic> event) {
    final reactions = event['reactions'];
    if (reactions is! List) return;

    final newBursts = <RoomReactionBurst>[];
    for (final item in reactions) {
      if (item is! Map<String, dynamic>) continue;
      final userId = item['userId'];
      final reaction = item['reaction'];
      if (userId is! String || reaction is! String) continue;
      final emoji = _roomReactionEmojis[reaction];
      if (emoji == null) continue;
      newBursts.add(
        RoomReactionBurst(_nextReactionId++, userId, reaction, emoji),
      );
    }
    if (newBursts.isEmpty) return;

    final combined = [...reactionBursts, ...newBursts];
    reactionBursts = combined.length > 24
        ? combined.sublist(combined.length - 24)
        : combined;
    _reactionExpiry?.cancel();
    _reactionExpiry = Timer(const Duration(milliseconds: 2800), () {
      reactionBursts = [];
      notifyListeners();
    });
    notifyListeners();
  }

  void _scheduleRefresh() {
    if (_closed || _timer?.isActive == true) return;
    _timer = Timer(const Duration(milliseconds: 180), refresh);
  }

  Future<void> refresh() async {
    final id = roomId, media = _media;
    if (_closed || id == null || !connected) return;
    if (_fetching) {
      _refreshAgain = true;
      return;
    }
    _fetching = true;
    // Only recovery is visible; routine snapshot updates should stay quiet.
    if (!fresh) notifyListeners();
    try {
      final result = JoinedRoom.fromJson(
        (await api.snapshot(id)).data as Map<String, dynamic>,
      );
      if (_closed || roomId != id || media != _media || !connected) return;
      joined = result;
      _roomElapsed.start();
      if (activityDraftKey != null &&
          activityDraftKey != result.activityDraftKey) {
        clearActivityDraft();
      }
      final serverNow = result.snapshot['engagement']?['serverNow'];
      if (serverNow is num) {
        _serverClockOffsetMillis =
            serverNow.toInt() - DateTime.now().millisecondsSinceEpoch;
      }
      _refreshSeatCountdown();
      if (result.role != 'LISTENER') _clearMicroMicInvite();
      if (result.room.count > 1 || result.role != 'HOST') {
        soloRoomIdleWarningTargetUserId = null;
      }
      fresh = true;
      _refreshActivityPacing();
      error = null;
      final participant = media?.localParticipant;
      if (participant != null &&
          (micOn || _unmuteInFlight) &&
          (result.role == 'LISTENER' ||
              result.hostMuted(participant.identity) ||
              !mayPublish)) {
        await _stopMicrophone();
      }
      if (result.role == 'LISTENER') _pendingMute = false;
      if (_pendingMute && !_closed && media == _media && connected) {
        try {
          await api.selfMute(id, true);
          if (media == _media && roomId == id) _pendingMute = false;
        } catch (e) {
          fresh = false;
          error = e;
        }
      }
    } catch (e) {
      if (_closed || roomId != id || media != _media) return;
      fresh = false;
      error = e;
      if (e is ApiFailure && [403, 404].contains(e.status)) {
        await _releaseMedia();
        if (roomId != id) return;
        final ended = _isClosedRoom(e);
        unavailableRoom = (roomId: id, ended: ended);
        _finishRoomSummary(completed: ended);
        roomId = null;
        joined = null;
        soloRoomIdleWarningTargetUserId = null;
        _pendingMute = false;
        draft = '';
        draftMentions = [];
        draftReplyTo = null;
        clearActivityDraft();
      }
    } finally {
      _fetching = false;
      notifyListeners();
      if (_refreshAgain) {
        _refreshAgain = false;
        _scheduleRefresh();
      }
    }
  }

  Future<bool> sendReaction(String reaction) {
    if (!_roomReactionEmojis.containsKey(reaction)) return Future.value(false);
    return perform((id) => api.reactToRoom(id, reaction));
  }

  Future<bool> keepSoloRoomAlive(String hostId) async {
    final id = roomId;
    if (_closed ||
        busy ||
        id == null ||
        !connected ||
        !fresh ||
        joined?.role != 'HOST' ||
        soloRoomIdleWarningTargetUserId != hostId) {
      return false;
    }
    final keptAlive = await perform(api.keepalive);
    if (keptAlive && roomId == id) {
      soloRoomIdleWarningTargetUserId = null;
      notifyListeners();
    }
    return keptAlive;
  }

  bool canRespondToMicroMicInvite(bool accept, {String? expectedInviteId}) {
    final id = roomId, invite = microMicInvite, current = joined;
    return !_closed &&
        !busy &&
        id != null &&
        connected &&
        fresh &&
        current != null &&
        current.room.id == id &&
        current.role == 'LISTENER' &&
        (!accept || current.hasSeat) &&
        invite != null &&
        (expectedInviteId == null || invite.id == expectedInviteId) &&
        invite.expiresAt.isAfter(DateTime.now());
  }

  Future<bool> respondToMicroMicInvite(
    bool accept, {
    String? expectedInviteId,
  }) async {
    if (!canRespondToMicroMicInvite(
      accept,
      expectedInviteId: expectedInviteId,
    )) {
      return false;
    }
    final invite = microMicInvite!;
    final accepted = await perform(
      (roomId) => api.respondToMicroMicInvite(roomId, invite.id, accept),
    );
    if (accepted && microMicInvite?.id == invite.id) {
      _clearMicroMicInvite();
      notifyListeners();
    } else if (microMicInvite?.id == invite.id &&
        error is ApiFailure &&
        (error as ApiFailure).status == 404) {
      _clearMicroMicInvite();
      notifyListeners();
    }
    return accepted;
  }

  void _queueNetworkMode(String mode) {
    if (_closed || mode == _pendingNetworkMode) return;
    if (mode == _reportedNetworkMode && !_sendingNetworkMode) {
      _pendingNetworkMode = null;
      _networkModeTimer?.cancel();
      _networkModeTimer = null;
      return;
    }
    _pendingNetworkMode = mode;
    _scheduleNetworkMode();
  }

  void _scheduleNetworkMode() {
    final mode = _pendingNetworkMode;
    if (_closed || _sendingNetworkMode || mode == null) return;
    if (mode == _reportedNetworkMode) {
      _pendingNetworkMode = null;
      return;
    }
    final lastAttempt = _lastNetworkModeAttempt;
    final remaining = lastAttempt == null
        ? Duration.zero
        : const Duration(seconds: 3) - DateTime.now().difference(lastAttempt);
    if (remaining > Duration.zero) {
      _networkModeTimer ??= Timer(remaining, () {
        _networkModeTimer = null;
        unawaited(_sendNetworkMode());
      });
      return;
    }
    unawaited(_sendNetworkMode());
  }

  Future<void> _sendNetworkMode() async {
    final id = roomId, media = _media, mode = _pendingNetworkMode;
    if (_closed || mode == null || id == null || media == null || !connected) {
      _pendingNetworkMode = null;
      return;
    }
    var primaryTrackSids = <String>[];
    var secondaryTrackSids = <String>[];
    if (mode == 'LOW_BANDWIDTH') {
      final activeSpeakerIds = media.activeSpeakers
          .map((participant) => participant.identity)
          .toSet();
      for (final participant in media.remoteParticipants.values) {
        for (final publication in participant.audioTrackPublications) {
          if (publication.source != lk.TrackSource.microphone) continue;
          if (activeSpeakerIds.contains(participant.identity) ||
              primaryTrackSids.length < 2) {
            primaryTrackSids.add(publication.sid);
          } else {
            secondaryTrackSids.add(publication.sid);
          }
        }
      }
      primaryTrackSids = primaryTrackSids.take(20).toList();
      secondaryTrackSids = secondaryTrackSids.take(20).toList();
      if (secondaryTrackSids.isEmpty) {
        _pendingNetworkMode = null;
        return;
      }
    }
    _pendingNetworkMode = null;
    _sendingNetworkMode = true;
    _lastNetworkModeAttempt = DateTime.now();
    try {
      await api.updateNetworkMode(
        id,
        mode: mode,
        secondaryTrackSidsToDrop: secondaryTrackSids,
        primaryTrackSidsToKeep: primaryTrackSids,
      );
      if (roomId == id && _media == media) _reportedNetworkMode = mode;
    } catch (_) {
    } finally {
      if (roomId == id && _media == media) {
        _sendingNetworkMode = false;
        if (_pendingNetworkMode == _reportedNetworkMode) {
          _pendingNetworkMode = null;
        }
        _scheduleNetworkMode();
      }
    }
  }

  bool isMicroMicSeat(String userId) {
    final participant = _participant(userId);
    return participant?.attributes['seatMode'] == 'MICRO_MIC';
  }

  Listenable? participantListenable(String userId) => _participant(userId);

  bool? participantIsSpeaking(String userId) =>
      _participant(userId)?.isSpeaking;

  bool? participantIsMuted(String userId) => _participant(userId)?.isMuted;

  /// Host opt-in for timed Hot Seat/Word Clue rounds. Quiz and poll deadlines
  /// already run on the server, so the client never schedules their mutations.
  bool get activityPacingEnabled =>
      _pacedActivity == (roomId, joined?.activity?['id']);

  bool get canPaceActivity {
    final room = joined;
    final activity = room?.activity;
    return room?.isHost == true &&
        activity?['id'] is String &&
        activity?['endsAt'] is int &&
        ((activity?['type'] == 'HOT_SEAT' && activity?['turn'] is int) ||
            (activity?['type'] == 'WORD_CHALLENGE' &&
                activity?['answerText'] == null));
  }

  void setActivityPacing(bool enabled) {
    if (!enabled) {
      _clearActivityPacing();
    } else {
      if (!canPaceActivity || !connected || !fresh || busy || roomId == null) {
        return;
      }
      _pacedActivity = (roomId!, joined!.activity!['id'] as String);
      _refreshActivityPacing();
    }
    notifyListeners();
  }

  void _clearActivityPacing() {
    _activityPacingTimer?.cancel();
    _activityPacingTimer = null;
    _pacedActivity = null;
    _attemptedDeadline = null;
  }

  void _refreshActivityPacing() {
    _activityPacingTimer?.cancel();
    _activityPacingTimer = null;
    if (_pacedActivity == null) return;
    if (!activityPacingEnabled || !canPaceActivity || !connected || !fresh) {
      _clearActivityPacing();
      return;
    }
    final activity = joined!.activity!;
    final id = activity['id'] as String;
    final deadline = activity['endsAt'] as int;
    final turn = activity['turn'];
    final wait = deadline - serverNowMillis;
    // Never catch up an expired timer when returning from a stale snapshot.
    if (wait <= 0 || _attemptedDeadline == (id, deadline)) {
      _clearActivityPacing();
      return;
    }
    _activityPacingTimer = Timer(Duration(milliseconds: wait), () async {
      final current = joined?.activity;
      if (_closed ||
          !activityPacingEnabled ||
          !canPaceActivity ||
          !connected ||
          !fresh ||
          busy ||
          current?['endsAt'] != deadline ||
          current?['turn'] != turn ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          serverNowMillis < deadline) {
        _clearActivityPacing();
        if (!_closed) notifyListeners();
        return;
      }
      _attemptedDeadline = (id, deadline);
      final engagement = EngagementApi(api.http);
      final success = await perform((room) async {
        if (current?['type'] == 'HOT_SEAT') {
          await engagement.nextTurn(room, id, expectedTurn: turn as int);
        } else {
          await engagement.reveal(room, id);
        }
      });
      if (_closed) return;
      if (!success) _clearActivityPacing();
      notifyListeners();
    });
  }

  int get serverNowMillis =>
      DateTime.now().millisecondsSinceEpoch + _serverClockOffsetMillis;

  int? microMicSecondsRemaining(String userId) {
    final participant = _participant(userId);
    if (participant?.attributes['seatMode'] != 'MICRO_MIC') return null;
    final expiry = int.tryParse(participant?.attributes['softExpiresAt'] ?? '');
    if (expiry == null || expiry <= 0) return null;
    final now =
        DateTime.now().millisecondsSinceEpoch + _serverClockOffsetMillis;
    return ((expiry - now) / 1000).ceil().clamp(0, 3600);
  }

  lk.Participant? _participant(String userId) {
    final media = _media;
    if (media == null) return null;
    final local = media.localParticipant;
    if (local?.identity == userId) return local;
    for (final remote in media.remoteParticipants.values) {
      if (remote.identity == userId) return remote;
    }
    return null;
  }

  void _refreshSeatCountdown() {
    final participants = _currentParticipants;
    final hasLiveCountdown = participants.any((participant) {
      final expiresAt = int.tryParse(
        participant.attributes['softExpiresAt'] ?? '',
      );
      return participant.attributes['seatMode'] == 'MICRO_MIC' &&
          expiresAt != null &&
          expiresAt >
              DateTime.now().millisecondsSinceEpoch + _serverClockOffsetMillis;
    });
    if (!hasLiveCountdown) {
      _seatCountdown?.cancel();
      _seatCountdown = null;
      return;
    }
    _seatCountdown ??= Timer.periodic(const Duration(seconds: 1), (_) {
      final hasTimeLeft = _currentParticipants.any(
        (participant) =>
            (microMicSecondsRemaining(participant.identity) ?? 0) > 0,
      );
      if (!hasTimeLeft) {
        _seatCountdown?.cancel();
        _seatCountdown = null;
      }
      notifyListeners();
    });
  }

  List<lk.Participant> get _currentParticipants => [
    ?_media?.localParticipant,
    ...?_media?.remoteParticipants.values,
  ];

  Future<bool> extendMicroMic(String targetUserId) async {
    final id = roomId,
        current = joined,
        localId = _media?.localParticipant?.identity;
    final mayManageAnother = current?.canManage == true;
    if (_closed ||
        busy ||
        id == null ||
        !connected ||
        !fresh ||
        current == null ||
        (!mayManageAnother && targetUserId != localId) ||
        !current.speakers.any((speaker) => speaker.id == targetUserId) ||
        !isMicroMicSeat(targetUserId)) {
      return false;
    }
    return perform((id) => api.extendMicroMic(id, targetUserId));
  }

  void _clearMicroMicInvite() {
    _microMicInviteExpiry?.cancel();
    _microMicInviteExpiry = null;
    microMicInvite = null;
  }

  DateTime? stageInvitationDeadline(String userId) => joined
      ?.stageInviteExpiryFor(userId)
      ?.subtract(Duration(milliseconds: _serverClockOffsetMillis));

  Future<bool> acceptStageInvitation(String expectedRoomId, String userId) {
    final current = joined;
    // Accepting an invite never requests permission or turns the mic on.
    if (roomId != expectedRoomId ||
        current == null ||
        current.room.id != expectedRoomId ||
        !current.invited(userId) ||
        stageInvitationDeadline(userId)?.isAfter(DateTime.now()) == false ||
        !current.hasSeat ||
        current.speakers.any((speaker) => speaker.id == userId) ||
        micOn ||
        _unmuteInFlight) {
      return Future.value(false);
    }
    return perform(api.acceptInvite);
  }

  bool canRespondToRaisedHand(
    String expectedRoomId,
    String targetUserId, {
    required bool approve,
  }) {
    final current = joined;
    return !_closed &&
        roomId == expectedRoomId &&
        current != null &&
        current.room.id == expectedRoomId &&
        connected &&
        fresh &&
        !busy &&
        current.canManage &&
        current.raised(targetUserId) &&
        (!approve || current.hasSeat) &&
        !current.speakers.any((speaker) => speaker.id == targetUserId);
  }

  Future<bool> respondToRaisedHand(
    String expectedRoomId,
    String targetUserId, {
    required bool approve,
  }) {
    if (!canRespondToRaisedHand(
      expectedRoomId,
      targetUserId,
      approve: approve,
    )) {
      return Future.value(false);
    }
    return perform(
      (id) => approve
          ? api.approve(id, targetUserId)
          : api.lowerHand(id, targetUserId),
    );
  }

  Future<bool> perform(Future<void> Function(String) action) async {
    final id = roomId;
    if (_closed || busy || id == null || !connected || !fresh) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action(id);
      await refresh();
      return true;
    } catch (e) {
      await refresh();
      error = e;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _stopMicrophone() async {
    _micIntent++;
    _pendingMute = true;
    try {
      await _media?.localParticipant?.setMicrophoneEnabled(false);
    } catch (e) {
      // Disconnect if the native audio track cannot be muted.
      try {
        await _releaseMedia();
      } catch (_) {
        // An uncertain teardown retains the shared lease.
      }
      fresh = false;
      error = e;
    }
    notifyListeners();
  }

  Future<void> suspendMicrophone() async {
    if (_closed || (!micOn && !_unmuteInFlight)) return;
    await microphone(false);
  }

  Future<void> microphone(bool enable) async {
    if (!enable) {
      await _stopMicrophone();
      await refresh();
      return;
    }
    await perform((id) async {
      final media = _media;
      final participant = media?.localParticipant;
      final intent = ++_micIntent;
      bool permitted() =>
          !_closed &&
          connected &&
          media == _media &&
          intent == _micIntent &&
          mayPublish &&
          joined != null &&
          joined!.role != 'LISTENER' &&
          !joined!.hostMuted(participant!.identity);
      if (participant == null || !permitted() || _pendingMute) {
        throw const ApiFailure(403);
      }
      _unmuteInFlight = true;
      try {
        await api.selfMute(id, false);
        if (!permitted()) throw const ApiFailure(403);
        final track = await participant.setMicrophoneEnabled(true);
        if (!permitted()) throw const ApiFailure(403);
        if (track == null || !micOn) throw MicrophoneFailure.unavailable;
      } catch (e) {
        if (media == _media && !_closed) await _stopMicrophone();
        if (e.toString().contains('NotAllowedError')) {
          throw MicrophoneFailure.permissionDenied;
        }
        rethrow;
      } finally {
        _unmuteInFlight = false;
      }
    });
  }

  Future<void> leave({String? successor}) async {
    final id = roomId;
    if (busy || id == null) return;
    busy = true;
    error = null;
    fresh = false;
    notifyListeners();
    try {
      if (micOn) await _media?.localParticipant?.setMicrophoneEnabled(false);
      try {
        await api.leave(id, successor);
      } on ApiFailure catch (e) {
        if (e.status != 404) rethrow;
      }
      await _releaseMedia();
      _finishRoomSummary(completed: true);
      roomId = null;
      joined = null;
      soloRoomIdleWarningTargetUserId = null;
      _pendingMute = false;
      draft = '';
      draftMentions = [];
      draftReplyTo = null;
      clearActivityDraft();
    } catch (e) {
      error = e;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> updateRoomSettings({
    required String title,
    required String topic,
    required int maxStageSeats,
  }) async {
    final id = roomId;
    final currentRoom = joined;
    if (_closed ||
        busy ||
        id == null ||
        !connected ||
        !fresh ||
        currentRoom?.role != 'HOST') {
      throw const ApiFailure(403);
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _saveRoomSettings(
        id,
        title: title,
        topic: topic,
        maxStageSeats: maxStageSeats,
      );
      await refresh();
    } catch (e) {
      error = e;
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _saveRoomSettings(
    String id, {
    required String title,
    required String topic,
    required int maxStageSeats,
  }) async {
    try {
      final response = await api.updateSettings(
        id,
        title: title,
        topic: topic,
        maxStageSeats: maxStageSeats,
      );
      _applyRoomMetadata(id, response.data as Map<String, dynamic>);
    } catch (mutationError) {
      final settingsApplied = await _roomSettingsMatchServer(
        id,
        title: title,
        topic: topic,
        maxStageSeats: maxStageSeats,
      );
      if (!settingsApplied) {
        await refresh();
        rethrow;
      }
    }
  }

  Future<bool> _roomSettingsMatchServer(
    String id, {
    required String title,
    required String topic,
    required int maxStageSeats,
  }) async {
    try {
      final response = await api.room(id);
      final data = response.data as Map<String, dynamic>;
      final settingsMatch =
          data['title'] == title &&
          (data['topic'] as String? ?? '') == topic &&
          data['maxStageSeats'] == maxStageSeats;
      if (!settingsMatch) return false;

      try {
        _applyRoomMetadata(id, data);
      } catch (_) {}
      return true;
    } catch (_) {
      return false;
    }
  }

  void _applyRoomMetadata(String id, Map<String, dynamic> data) {
    if (roomId != id || joined == null) return;
    joined = joined!.withRoomMetadata(data);
    notifyListeners();
  }

  Future<void> closeRoom() async {
    final id = roomId;
    if (_closed ||
        busy ||
        id == null ||
        !connected ||
        !fresh ||
        joined?.role != 'HOST') {
      throw const ApiFailure(403);
    }
    busy = true;
    error = null;
    fresh = false;
    notifyListeners();
    try {
      await _stopMicrophoneBeforeRoomClose();
      final closeError = await _closeRoomRemotely(id);
      if (closeError != null) {
        await refresh();
        error = closeError;
        throw closeError;
      }
      unavailableRoom = (roomId: id, ended: true);
      await _releaseClosedRoomSession();
    } catch (e) {
      error = e;
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _stopMicrophoneBeforeRoomClose() async {
    if (!micOn) return;
    try {
      await _media?.localParticipant?.setMicrophoneEnabled(false);
    } catch (_) {
      try {
        await _releaseMedia();
      } catch (_) {}
    }
  }

  Future<Object?> _closeRoomRemotely(String id) async {
    try {
      await api.closeRoom(id);
      return null;
    } catch (mutationError) {
      if (_isClosedRoom(mutationError)) return null;
      try {
        await api.room(id);
      } on ApiFailure catch (readError) {
        if (_isClosedRoom(readError)) return null;
      } catch (_) {}
      return mutationError;
    }
  }

  Future<void> _releaseClosedRoomSession() async {
    try {
      await _releaseMedia();
    } catch (_) {}
    _finishRoomSummary(completed: true);
    roomId = null;
    joined = null;
    soloRoomIdleWarningTargetUserId = null;
    _pendingMute = false;
    draft = '';
    draftMentions = [];
    draftReplyTo = null;
    clearActivityDraft();
  }

  Future<bool> transferHost(String member) async {
    final id = roomId;
    if (_closed ||
        busy ||
        id == null ||
        !connected ||
        !fresh ||
        joined?.role != 'HOST' ||
        member == joined?.hostId) {
      error = const ApiFailure(403);
      notifyListeners();
      return false;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      try {
        await api.transferHost(id, member);
      } catch (mutationError) {
        if (!await _hostTransferWasApplied(id, member)) {
          error = mutationError;
          return false;
        }
      }
      await refresh();
      return true;
    } catch (e) {
      error = e;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> kickParticipant(String actor, String target) async {
    final id = roomId;
    final current = joined;
    if (_closed ||
        busy ||
        id == null ||
        !connected ||
        !fresh ||
        current == null ||
        !current.canModerate(actor, target)) {
      error = const ApiFailure(403);
      notifyListeners();
      return false;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      try {
        await api.kickParticipant(id, target);
      } catch (mutationError) {
        if (await _participantRemainsAfterKickError(id, target)) {
          await refresh();
          error = mutationError;
          return false;
        }
      }
      await refresh();
      return true;
    } catch (e) {
      error = e;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> _hostTransferWasApplied(String id, String targetUserId) async {
    await refresh();
    return roomId == id &&
        joined?.hostId == targetUserId &&
        joined?.role != 'HOST';
  }

  Future<bool> _participantRemainsAfterKickError(
    String id,
    String targetUserId,
  ) async {
    try {
      final participants = (await api.participants(id)).data as List;
      return participants.cast<Map<String, dynamic>>().any(
        (participant) => participant['userId'] == targetUserId,
      );
    } catch (_) {
      return true;
    }
  }

  bool _isClosedRoom(Object error) =>
      error is ApiFailure &&
      error.status == 404 &&
      error.problemType ==
          'urn:SadaFM:live-communication:problem:voice-room-not-found';

  Future<void> _releaseMedia() {
    if (_mediaReleaseFailure case final failure?) return Future.error(failure);
    return _releasingMedia ??= _releaseOwnedAudio().whenComplete(() {
      _releasingMedia = null;
    });
  }

  Future<void> _releaseOwnedAudio() async {
    try {
      await _disposeMedia();
      if (_ownsAudio) {
        await _stopPlayback?.call();
        _ownsAudio = false;
        _audioGate?.release(this);
      }
    } catch (e) {
      _mediaReleaseFailure = e;
      rethrow;
    }
  }

  Future<void> _disposeMedia() async {
    // A native start already queued on the main thread must settle before
    // attempting stop. Keep the shared lease throughout both operations.
    try {
      await _preparingAudio;
    } catch (_) {
      // Even a rejected start is followed by a best-effort native stop.
    }
    _lastHandRaiseEvent = null;
    _handRaiseCueCooldown
      ..stop()
      ..reset();
    _roomElapsed.stop();
    _micIntent++;
    _timer?.cancel();
    _reactionExpiry?.cancel();
    _seatCountdown?.cancel();
    _seatCountdown = null;
    _clearActivityPacing();
    _networkModeTimer?.cancel();
    _networkModeTimer = null;
    _pendingNetworkMode = null;
    _sendingNetworkMode = false;
    _reportedNetworkMode = 'OPTIMAL';
    _lastNetworkModeAttempt = null;
    _clearMicroMicInvite();
    reactionBursts = [];
    final events = _events, media = _media, connecting = _connectingMedia;
    _events = null;
    _media = null;
    try {
      await events?.dispose();
    } finally {
      if (media != null) {
        try {
          await media.disconnect();
          if (connecting != null) {
            try {
              await connecting;
            } catch (_) {
              // Disconnect normally rejects an in-flight connect.
            }
            // A connection that won the race is also torn down.
            if (media.connectionState != lk.ConnectionState.disconnected) {
              await media.disconnect();
            }
          }
        } finally {
          await media.dispose();
        }
      }
    }
  }

  @override
  void dispose() {
    _closed = true;
    _clearActivityPacing();
    _lastRoomSummary = null;
    unawaited(_releaseMedia().catchError((Object _) {}));
    super.dispose();
  }
}
