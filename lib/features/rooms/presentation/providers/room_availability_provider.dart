import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/core/network/server_events.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';

const maxAvailabilityRooms = 64;
final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

bool validAvailabilityRoomId(String id) =>
    id.length == 36 && _uuid.hasMatch(id);

/// Newest first, with a user-requested older invitation included if loaded.
/// Sorting produces a stable family key even when message order changes.
String? roomAvailabilityScope(Iterable<String> newest, {String? priority}) {
  final ids = newest
      .where(validAvailabilityRoomId)
      .map((id) => id.toLowerCase())
      .toSet();
  final preferred = priority?.toLowerCase();
  final bounded = [
    if (ids.contains(preferred)) preferred!,
    ...ids.where((id) => id != preferred),
  ].take(maxAvailabilityRooms).toList()..sort();
  return bounded.isEmpty ? null : bounded.join(',');
}

/// The backend emits complete, viewer-authorized exact-ID snapshots, not
/// directory entries. An omitted ID is unavailable, never proof of closure.
Stream<Set<String>> watchRoomAvailability(
  ApiClient api,
  http.Client transport,
  String scope,
) async* {
  final expected = scope.split(',').toSet();
  if (expected.isEmpty ||
      expected.length > maxAvailabilityRooms ||
      expected.any((id) => !validAvailabilityRoomId(id))) {
    throw const FormatException('Invalid room availability scope');
  }
  Set<String>? previous;
  await for (final event in openEvents(
    api,
    transport,
    ['voice-rooms', 'feed'],
    query: {'availabilityRoomIds': scope},
  ).timeout(const Duration(seconds: 45))) {
    if (event.name == 'ping' || event.data.isEmpty) continue;
    final data = jsonDecode(event.data);
    if (data is! Map ||
        data['type'] != 'ROOM_AVAILABILITY' ||
        data['roomIds'] is! List ||
        data['availableRoomIds'] is! List) {
      throw const FormatException('Room availability feed unsupported');
    }
    final ids = (data['roomIds'] as List);
    final available = (data['availableRoomIds'] as List);
    if (ids.length != expected.length ||
        ids.any(
          (id) => id is! String || !expected.contains(id.toLowerCase()),
        ) ||
        ids.map((id) => (id as String).toLowerCase()).toSet().length !=
            expected.length ||
        available.any(
          (id) => id is! String || !expected.contains(id.toLowerCase()),
        )) {
      throw const FormatException('Unexpected room availability scope');
    }
    final confirmed = Set<String>.unmodifiable(
      available.cast<String>().map((id) => id.toLowerCase()),
    );
    if (!setEquals(previous, confirmed)) {
      previous = confirmed;
      yield confirmed;
    }
  }
  throw http.ClientException('Room availability feed ended');
}

/// One stream per exact-ID scope; all visible cards share it. No per-card HTTP
/// polling, no directory fallback, and no stale Join after an error.
final roomAvailabilityProvider = StreamProvider.autoDispose
    .family<Set<String>, String>(
      (ref, scope) {
        final api = ref.watch(roomClientProvider);
        final transport = http.Client();
        ref.onDispose(transport.close);
        return watchRoomAvailability(api, transport, scope);
      },
      retry: (count, error) =>
          count < 4 && error is! FormatException && error is! ApiFailure
          ? Duration(seconds: 1 << count)
          : null,
    );
