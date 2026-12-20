import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sadafm_mobile/core/platform/room_audio_gate.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

final dmAudioSupportedProvider = Provider(
  (_) => Platform.isAndroid || Platform.isIOS,
);

final dmAudioProvider = Provider.autoDispose((ref) {
  ref.watch(sessionProvider.select((state) => state.asData?.value));
  final room = ref.watch(liveVoiceProvider);
  final gate = ref.watch(roomAudioGateProvider);
  final controller = DmAudioController(
    permitted: () =>
        ref.read(dmAudioSupportedProvider) &&
        !gate.reserved &&
        room.roomId == null &&
        !room.busy,
  );
  var wasAllowed = controller.available;
  void roomChanged() {
    final allowed = controller.available;
    if (allowed == wasAllowed) return;
    wasAllowed = allowed;
    if (!allowed) controller.cancel();
    controller.availabilityChanged();
  }

  room.addListener(roomChanged);
  gate.addListener(roomChanged);
  ref.onDispose(() {
    room.removeListener(roomChanged);
    gate.removeListener(roomChanged);
    controller.dispose();
  });
  return controller;
});

/// One foreground audio owner. Native capture/playback never runs alongside
/// an active LiveKit room, after sign-out, or when a route is interrupted.
class DmAudioController extends ChangeNotifier {
  DmAudioController({required this.permitted}) {
    _life = AppLifecycleListener(
      // Permission dialogs may temporarily inactivate the Flutter view.
      onInactive: () {
        if (recording ||
            playingId != null ||
            (changingRecording && !_askingPermission)) {
          cancel();
        }
      },
      onPause: cancel,
    );
  }

  final bool Function() permitted;
  static const _channel = MethodChannel('sadafm/voice_notes');
  late final AppLifecycleListener _life;
  bool recording = false, changingRecording = false, loadingPlayback = false;
  String? playingId;
  Object? error;
  int _generation = 0;
  bool _disposed = false, _askingPermission = false;

  bool get available => !_disposed && permitted();
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void availabilityChanged() => _notify();

  Future<bool> startRecording() async {
    if (!available || changingRecording || recording) return false;
    cancelPlayback();
    final generation = ++_generation;
    changingRecording = true;
    error = null;
    _notify();
    try {
      _askingPermission = true;
      final granted = Platform.isIOS
          ? await _channel.invokeMethod<bool>('requestMicrophonePermission') ==
                true
          : (await Permission.microphone.request()).isGranted;
      _askingPermission = false;
      if (_disposed ||
          generation != _generation ||
          !available ||
          (WidgetsBinding.instance.lifecycleState != null &&
              WidgetsBinding.instance.lifecycleState !=
                  AppLifecycleState.resumed)) {
        return false;
      }
      if (!granted) {
        error = PlatformException(code: 'microphone_denied');
        return false;
      }
      await _channel.invokeMethod<void>('startRecording');
      if (_disposed || generation != _generation || !available) {
        await _native('cancelRecording');
        return false;
      }
      recording = true;
      return true;
    } catch (e) {
      if (!_disposed && generation == _generation) error = e;
      return false;
    } finally {
      _askingPermission = false;
      if (!_disposed && generation == _generation) {
        changingRecording = false;
        _notify();
      }
    }
  }

  Future<DmVoiceNote?> stopRecording() async {
    if (!recording || changingRecording) return null;
    final generation = _generation;
    changingRecording = true;
    _notify();
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'stopRecording',
      );
      if (_disposed || generation != _generation || result == null) return null;
      return DmVoiceNote(
        result['bytes'] as Uint8List,
        result['durationMs'] as int,
      );
    } catch (e) {
      if (!_disposed && generation == _generation) error = e;
      return null;
    } finally {
      if (!_disposed && generation == _generation) {
        recording = false;
        changingRecording = false;
        _notify();
      }
    }
  }

  Future<void> play(String id, Future<Uint8List> Function() load) async {
    if (!available || recording || changingRecording) return;
    if (playingId == id) {
      cancelPlayback();
      return;
    }
    cancelPlayback();
    final generation = ++_generation;
    playingId = id;
    loadingPlayback = true;
    error = null;
    _notify();
    try {
      final bytes = await load();
      if (_disposed || generation != _generation || !available) return;
      loadingPlayback = false;
      _notify();
      await _channel.invokeMethod<void>('play', bytes);
    } catch (e) {
      if (!_disposed && generation == _generation) error = e;
    } finally {
      if (!_disposed && generation == _generation) {
        playingId = null;
        loadingPlayback = false;
        _notify();
      }
    }
  }

  Future<void> _native(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } catch (_) {
      // A stopped/deallocated native session needs no further action.
    }
  }

  void cancelPlayback({String? id}) {
    if (id != null && id != playingId) return;
    if (playingId == null) return;
    ++_generation;
    playingId = null;
    loadingPlayback = false;
    unawaited(_native('stopPlayback'));
    _notify();
  }

  void cancel() {
    cancelPlayback();
    if (!recording && !changingRecording) return;
    ++_generation;
    recording = false;
    changingRecording = false;
    unawaited(_native('cancelRecording'));
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    cancel();
    _life.dispose();
    super.dispose();
  }
}
