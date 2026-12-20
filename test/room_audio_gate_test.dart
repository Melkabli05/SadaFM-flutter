import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/platform/room_audio_gate.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

void main() {
  late RoomAudioGate gate;
  late int requests;
  late RoomApi api;

  setUp(() {
    gate = RoomAudioGate();
    requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response('', 403);
    });
    addTearDown(client.close);
    addTearDown(gate.dispose);
    api = RoomApi(
      ApiClient(
        origin: Uri.https('service.test'),
        client: client,
        accessToken: () async => 'token',
      ),
    );
  });

  test('join waits for acknowledged native handoff', () async {
    final ack = Completer<void>();
    final entered = Completer<void>();
    final voice = LiveVoice(
      api,
      audioGate: gate,
      prepareRoomAudio: () {
        entered.complete();
        return ack.future;
      },
    );
    addTearDown(voice.dispose);
    final joining = voice.connect('room');
    await entered.future;
    expect(gate.reserved, isTrue);
    expect(requests, 0);
    ack.complete();
    await joining;
    expect(requests, 1);
    expect(gate.reserved, isFalse);
  });

  test('create never calls backend when audio handoff fails', () async {
    final voice = LiveVoice(
      api,
      audioGate: gate,
      prepareRoomAudio: () async {
        throw StateError('native release failed');
      },
    );
    addTearDown(voice.dispose);
    await expectLater(
      voice.create(
        title: 'Practice',
        topic: 'Languages',
        targetLanguage: 'ar',
        nativeLanguage: 'en',
        maxStageSeats: 4,
      ),
      throwsStateError,
    );
    expect(requests, 0);
    expect(voice.roomId, isNull);
    expect(gate.reserved, isFalse);
  });

  test('old account disposal prevents late join', () async {
    final ack = Completer<void>();
    final entered = Completer<void>();
    final voice = LiveVoice(
      api,
      audioGate: gate,
      prepareRoomAudio: () {
        entered.complete();
        return ack.future;
      },
    );
    final joining = voice.connect('room');
    await entered.future;
    final released = Completer<void>();
    gate.addListener(() {
      if (!gate.reserved && !released.isCompleted) released.complete();
    });
    voice.dispose();
    expect(gate.reserved, isTrue);
    ack.complete();
    await joining;
    await released.future;
    expect(requests, 0);
    expect(gate.reserved, isFalse);
  });

  test(
    'join waits for foreground start and keeps lease until stop completes',
    () async {
      final start = Completer<void>(), stop = Completer<void>();
      final starting = Completer<void>(), stopping = Completer<void>();
      final voice = LiveVoice(
        api,
        audioGate: gate,
        startPlayback: () {
          starting.complete();
          return start.future;
        },
        stopPlayback: () {
          stopping.complete();
          return stop.future;
        },
      );
      addTearDown(voice.dispose);
      final joining = voice.connect('room');
      await starting.future;
      expect(requests, 0);
      expect(gate.reserved, isTrue);
      start.complete();
      await stopping.future;
      expect(requests, 1);
      expect(gate.reserved, isTrue);
      expect(() => gate.reserve(Object()), throwsStateError);
      stop.complete();
      await joining;
      expect(gate.reserved, isFalse);
    },
  );

  test('separate room owners cannot overlap or release another lease', () {
    final old = Object(), next = Object();
    gate.reserve(old);
    expect(() => gate.reserve(next), throwsStateError);
    gate.release(next);
    expect(gate.reserved, isTrue);
    gate.release(old);
    gate.reserve(next);
    expect(gate.reserved, isTrue);
  });
}
