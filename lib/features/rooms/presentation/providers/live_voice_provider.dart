import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

final liveVoiceProvider = Provider.autoDispose((ref) {
  final session = LiveVoice(RoomApi(ref.watch(roomClientProvider)));
  ref.onDispose(session.dispose);
  return session;
});

enum MicrophoneFailure { permissionDenied, unavailable }

class RoomReactionBurst {
  const RoomReactionBurst(this.id, this.userId, this.reaction, this.emoji);
  final int id;
  final String userId, reaction, emoji;
}

class LiveVoice extends ChangeNotifier {
  LiveVoice(this.api, {lk.Room Function()? createMedia})
    : _createMedia = createMedia ?? lk.Room.new;
  final lk.Room Function() _createMedia;
  final RoomApi api;
  lk.Room? _media;
  lk.EventsListener<lk.RoomEvent>? _events;
  Timer? _timer, _reactionExpiry;
  int _nextReactionId = 0;
  bool _closed = false, _fetching = false, _refreshAgain = false;
  bool busy = false, fresh = false;
  int _micIntent = 0;
  bool _pendingMute = false;
  Object? error;
  String? roomId;
  JoinedRoom? joined;
  List<RoomReactionBurst> reactionBursts = [];
  String draft = '';
  bool get connected => _media?.connectionState == lk.ConnectionState.connected;
  bool get micOn => _media?.localParticipant?.isMicrophoneEnabled() ?? false;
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

  Future<void> connect(String id) async {
    if (busy || (roomId != null && roomId != id) || connected) return;
    busy = true;
    error = null;
    roomId = id;
    fresh = false;
    notifyListeners();
    try {
      await _releaseMedia();
      final response = (await api.join(id)).data as Map<String, dynamic>;
      if (_closed) return;
      await _connectMedia(response);
    } catch (e) {
      error = e;
      if (e is ApiFailure && [403, 404].contains(e.status) && joined == null) {
        roomId = null;
      }
      await _releaseMedia();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> create(
    String title,
    String targetLanguage,
    String nativeLanguage,
  ) async {
    if (busy || roomId != null) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await api.create(title, targetLanguage, nativeLanguage);
      if (_closed) return null;
      final grant = result.data as Map<String, dynamic>;
      roomId = grant['room']['id'] as String;
      await _connectMedia(grant);
    } catch (e) {
      error = e;
      await _releaseMedia();
      if (roomId == null) rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
    return roomId;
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
        fresh = false;
        if (micOn) unawaited(_stopMicrophone());
        notifyListeners();
      })
      ..on<lk.RoomReconnectedEvent>((_) {
        unawaited(refresh());
      })
      ..on<lk.RoomDisconnectedEvent>((_) {
        fresh = false;
        if (micOn) unawaited(_stopMicrophone());
        notifyListeners();
      })
      ..on<lk.ParticipantPermissionsUpdatedEvent>((_) {
        if (!mayPublish && micOn) unawaited(microphone(false));
        _scheduleRefresh();
      })
      ..on<lk.DataReceivedEvent>((event) {
        if (event.participantIdentity.isNotEmpty) return;
        if (event.topic == 'room-events') {
          _handleRoomEvent(event.data);
        } else if (event.topic == 'room-chat') {
          _scheduleRefresh();
        }
      });
    await media.connect(uri.toString(), response['mediaToken'] as String);
    await refresh();
  }

  void _handleRoomEvent(List<int> data) {
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(data));
    } on FormatException {
      _scheduleRefresh();
      return;
    }
    if (decoded is! Map<String, dynamic>) {
      _scheduleRefresh();
      return;
    }
    if (decoded['type'] != 'REACTIONS') {
      _scheduleRefresh();
      return;
    }
    if (decoded['roomId'] != roomId || decoded['reactions'] is! List) return;
    const emojis = {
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
    final next = <RoomReactionBurst>[];
    for (final item in (decoded['reactions'] as List)) {
      if (item is! Map<String, dynamic>) continue;
      final userId = item['userId'], reaction = item['reaction'];
      final emoji = emojis[reaction];
      if (userId is String && emoji != null) {
        next.add(
          RoomReactionBurst(
            _nextReactionId++,
            userId,
            reaction as String,
            emoji,
          ),
        );
      }
    }
    if (next.isEmpty) return;
    final combined = [...reactionBursts, ...next];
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
    try {
      final result = JoinedRoom.fromJson(
        (await api.snapshot(id)).data as Map<String, dynamic>,
      );
      if (_closed || roomId != id || media != _media || !connected) return;
      joined = result;
      fresh = true;
      error = null;
      final participant = media?.localParticipant;
      if (participant != null &&
          micOn &&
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
        roomId = null;
        joined = null;
        _pendingMute = false;
        draft = '';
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
    const allowed = {
      'THUMBS_UP',
      'HEART',
      'LAUGH',
      'CLAP',
      'FIRE',
      'PARTY',
      'SMILE',
      'SPARKLES',
      'WOW',
      'THANKS',
    };
    if (!allowed.contains(reaction)) return Future.value(false);
    return perform((id) => api.reactToRoom(id, reaction));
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
      await _releaseMedia();
      fresh = false;
      error = e;
    }
    notifyListeners();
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
      await api.selfMute(id, false);
      try {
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
      roomId = null;
      joined = null;
      _pendingMute = false;
      draft = '';
    } catch (e) {
      error = e;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _releaseMedia() async {
    _micIntent++;
    _timer?.cancel();
    _reactionExpiry?.cancel();
    reactionBursts = [];
    final events = _events, media = _media;
    _events = null;
    _media = null;
    await events?.dispose();
    if (media != null) {
      try {
        await media.disconnect();
      } finally {
        await media.dispose();
      }
    }
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(_releaseMedia());
    super.dispose();
  }
}
