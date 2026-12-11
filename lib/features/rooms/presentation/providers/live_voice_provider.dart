import 'dart:async';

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

class LiveVoice extends ChangeNotifier {
  LiveVoice(this.api);
  final RoomApi api;
  lk.Room? _media;
  lk.EventsListener<lk.RoomEvent>? _events;
  Timer? _timer;
  bool _closed = false, _fetching = false, _refreshAgain = false;
  bool busy = false, fresh = false;
  Object? error;
  String? roomId;
  JoinedRoom? joined;
  String draft = '';
  bool get connected => _media?.connectionState == lk.ConnectionState.connected;
  bool get micOn => _media?.localParticipant?.isMicrophoneEnabled() ?? false;
  bool get mayPublish =>
      _media?.localParticipant?.permissions.canPublish ?? false;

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
    final media = lk.Room();
    _media = media;
    _events = media.createListener()
      ..on<lk.RoomReconnectingEvent>((_) {
        fresh = false;
        notifyListeners();
      })
      ..on<lk.RoomReconnectedEvent>((_) {
        unawaited(refresh());
      })
      ..on<lk.RoomDisconnectedEvent>((_) {
        fresh = false;
        notifyListeners();
      })
      ..on<lk.ParticipantPermissionsUpdatedEvent>((_) {
        _scheduleRefresh();
      })
      ..on<lk.DataReceivedEvent>((e) {
        if (e.topic == 'room-events' || e.topic == 'room-chat') {
          _scheduleRefresh();
        }
      });
    await media.connect(uri.toString(), response['mediaToken'] as String);
    await refresh();
  }

  void _scheduleRefresh() {
    if (_closed || _timer?.isActive == true) return;
    _timer = Timer(const Duration(milliseconds: 180), refresh);
  }

  Future<void> refresh() async {
    final id = roomId;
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
      if (_closed || roomId != id || !connected) return;
      joined = result;
      fresh = true;
      error = null;
    } catch (e) {
      if (_closed || roomId != id) return;
      fresh = false;
      error = e;
      if (e is ApiFailure && [403, 404].contains(e.status)) {
        await _releaseMedia();
        roomId = null;
        joined = null;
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

  Future<void> microphone(bool enable) async {
    if (!enable) await _media?.localParticipant?.setMicrophoneEnabled(false);
    await perform((id) async {
      final participant = _media?.localParticipant;
      if (participant == null ||
          (enable && !participant.permissions.canPublish)) {
        throw const ApiFailure(403);
      }
      await api.selfMute(id, !enable);
      if (enable) {
        try {
          await participant.setMicrophoneEnabled(true);
        } catch (_) {
          await api.selfMute(id, true);
          rethrow;
        }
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
      draft = '';
    } catch (e) {
      error = e;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _releaseMedia() async {
    _timer?.cancel();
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
