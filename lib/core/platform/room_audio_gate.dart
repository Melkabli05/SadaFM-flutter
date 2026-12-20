import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final roomAudioGateProvider = Provider((ref) {
  final gate = RoomAudioGate();
  ref.onDispose(gate.dispose);
  return gate;
});

/// Shared across account-scoped room providers. A departing room owns audio
/// until native media teardown has completed, not merely until its UI closes.
class RoomAudioGate extends ChangeNotifier {
  Object? _owner;
  bool _disposed = false;

  bool get reserved => _owner != null;

  void reserve(Object owner) {
    if (_owner == owner) return;
    if (_disposed || reserved) {
      throw StateError('Room audio is still in use');
    }
    _owner = owner;
    notifyListeners();
  }

  void release(Object owner) {
    if (_owner != owner) return;
    _owner = null;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Native acknowledgement, not a best-effort cancellation. Both recording
/// and playback must relinquish the OS audio session before joining LiveKit.
Future<void> releaseVoiceNotesForRoom() async {
  if (Platform.isAndroid || Platform.isIOS) {
    await const MethodChannel('sadafm/voice_notes')
        .invokeMethod<void>('releaseForRoom');
  }
}

const _playbackChannel = MethodChannel('sadafm/room_playback');

Future<void> startRoomPlayback() async {
  if (Platform.isAndroid) await _playbackChannel.invokeMethod<void>('start');
}

Future<void> stopRoomPlayback() async {
  if (Platform.isAndroid) await _playbackChannel.invokeMethod<void>('stop');
}
