import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/data/discovery_api.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';

final roomDirectoryPageLoaderProvider = Provider((ref) {
  return RoomDirectoryPageLoader(DiscoveryApi(ref.watch(roomClientProvider)));
});

class RoomDirectoryPageLoader {
  const RoomDirectoryPageLoader(this._api);

  final DiscoveryApi _api;

  Future<RoomDirectoryPage> load({
    String? language,
    int size = 100,
    String? afterCreatedAt,
    String? afterId,
  }) async {
    final response = await _api.rooms(
      language: language,
      size: size,
      afterCreatedAt: afterCreatedAt,
      afterId: afterId,
    );
    return RoomDirectoryPage.fromJson(
      response.data as Map<String, dynamic>,
      requestedSize: size,
    );
  }
}

final liveDirectoryProvider = StreamProvider.autoDispose
    .family<LiveDirectoryUpdate, String?>(
      (ref, language) async* {
        final api = ref.watch(roomClientProvider);
        final transport = http.Client();
        ref.onDispose(transport.close);
        final directory = RoomDirectory();
        await for (final event in openEvents(
          api,
          transport,
          ['voice-rooms', 'feed'],
          query: {'targetLanguage': language},
        )) {
          if (event.name == 'ping' || event.data.isEmpty) continue;
          final update = directory.apply(
            jsonDecode(event.data) as Map<String, dynamic>,
          );
          if (update != null) yield update;
        }
        throw http.ClientException('Room feed ended');
      },
      retry: (count, error) =>
          count < 4 && error is! FormatException && error is! ApiFailure
          ? Duration(seconds: 1 << count)
          : null,
    );
