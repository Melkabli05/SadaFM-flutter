import 'package:flutter/services.dart';

enum RoomAudioRouteKind { speaker, earpiece, headphones, bluetooth, other }

typedef RoomAudioRoute = ({int? id, RoomAudioRouteKind kind, String? name});

typedef RoomAudioRoutes = ({
  RoomAudioRoute? current,
  List<RoomAudioRoute> choices,
});

/// The OS reports the selected route. LiveKit's speaker preference is not
/// inferred to be the active hardware.
class RoomAudioRoutePlatform {
  const RoomAudioRoutePlatform();
  static const _channel = MethodChannel('sadafm/room_audio_output');
  static const RoomAudioRoutes unavailable = (current: null, choices: []);

  Future<RoomAudioRoutes> read() async {
    try {
      final result = await _channel.invokeMapMethod<Object?, Object?>('routes');
      if (result == null) return unavailable;
      return (
        current: _decode(result['current']),
        choices: [
          if (result['choices'] case final List<Object?> choices)
            for (final item in choices)
              if (_decode(item) case final route? when route.id != null) route,
        ],
      );
    } on PlatformException {
      return unavailable;
    } on MissingPluginException {
      return unavailable;
    }
  }

  Future<bool> select(int id) async {
    try {
      return await _channel.invokeMethod<bool>('select', id) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  RoomAudioRoute? _decode(Object? value) {
    if (value is! Map || value['kind'] is! String) return null;
    final kind = switch (value['kind']) {
      'speaker' => RoomAudioRouteKind.speaker,
      'earpiece' => RoomAudioRouteKind.earpiece,
      'headphones' => RoomAudioRouteKind.headphones,
      'bluetooth' => RoomAudioRouteKind.bluetooth,
      _ => RoomAudioRouteKind.other,
    };
    return (
      id: value['id'] is int ? value['id'] as int : null,
      kind: kind,
      name: value['name'] is String ? value['name'] as String : null,
    );
  }
}
