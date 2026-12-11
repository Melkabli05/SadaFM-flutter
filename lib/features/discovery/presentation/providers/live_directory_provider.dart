import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';

final liveDirectoryProvider = StreamProvider.autoDispose<List<ListedRoom>>(
  (ref) async* {
    final api = ref.watch(roomClientProvider);
    final transport = http.Client();
    ref.onDispose(transport.close);
    final directory = RoomDirectory();
    await for (final event in openEvents(api, transport, [
      'voice-rooms',
      'feed',
    ])) {
      if (event.name == 'ping' || event.data.isEmpty) continue;
      final rooms = directory.apply(
        jsonDecode(event.data) as Map<String, dynamic>,
      );
      if (rooms != null) yield rooms;
    }
    throw http.ClientException('Room feed ended');
  },
  retry: (count, error) =>
      count < 4 && error is! FormatException && error is! ApiFailure
      ? Duration(seconds: 1 << count)
      : null,
);
