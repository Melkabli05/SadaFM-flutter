import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';

class RoomGifSearch {
  RoomGifSearch({required this.client, required this.apiKey});

  static const _pageSize = 32;

  final http.Client client;
  final String apiKey;
  Completer<void>? _pendingAbort;

  bool get available => apiKey.trim().isNotEmpty;

  Future<List<RoomGif>> search(
    String query, {
    String? customerId,
    String? locale,
  }) async {
    if (!available) return const [];
    _cancelPending();
    final abort = Completer<void>();
    _pendingAbort = abort;
    final normalizedQuery = query.trim();
    final endpoint = normalizedQuery.isEmpty ? 'trending' : 'search';
    final uri = Uri.https('api.klipy.com', '/api/v1/$apiKey/gifs/$endpoint', {
      'per_page': '$_pageSize',
      'content_filter': 'medium',
      if (normalizedQuery.isNotEmpty) 'q': normalizedQuery,
      if (customerId != null && customerId.isNotEmpty)
        'customer_id': customerId,
      'locale': ?locale,
    });

    try {
      final response = await client.send(
        http.AbortableRequest('GET', uri, abortTrigger: abort.future),
      );
      final body = await http.Response.fromStream(response);
      if (body.statusCode < 200 || body.statusCode >= 300) {
        throw http.ClientException('GIF search returned ${body.statusCode}');
      }
      final payload = jsonDecode(body.body);
      return parseRoomGifs(payload);
    } on http.RequestAbortedException {
      return const [];
    } finally {
      if (identical(_pendingAbort, abort)) _pendingAbort = null;
    }
  }

  void cancel() {
    _cancelPending();
  }

  void _cancelPending() {
    final pending = _pendingAbort;
    if (pending != null && !pending.isCompleted) pending.complete();
    _pendingAbort = null;
  }

  static String? localeForLanguage(String language) =>
      switch (language.toLowerCase()) {
        'de' => 'de',
        'es' => 'es',
        'fr' => 'fr',
        'it' => 'it',
        'ja' => 'jp',
        'pt' => 'pt',
        _ => null,
      };

  static List<RoomGif> parseRoomGifs(Object? response) {
    if (response is! Map<String, dynamic>) return const [];
    final outer = response['data'];
    final values = switch (outer) {
      List values => values,
      Map<String, dynamic> data when data['data'] is List =>
        data['data'] as List,
      _ => const <Object?>[],
    };
    final items = <RoomGif>[];
    final seen = <String>{};
    for (final raw in values) {
      final item = _parseItem(raw);
      if (item != null && seen.add(item.id)) items.add(item);
    }
    return items;
  }

  static RoomGif? _parseItem(Object? raw) {
    if (raw is! Map<String, dynamic> ||
        (raw['type'] is String && raw['type'] != 'gif')) {
      return null;
    }
    final rawId = raw['id'] ?? raw['slug'];
    final id = rawId?.toString().trim() ?? '';
    final file = raw['file'];
    if (id.isEmpty || file is! Map<String, dynamic>) return null;
    final preview = _firstRendition(file, const [
      ('sm', 'webp'),
      ('sm', 'gif'),
      ('xs', 'webp'),
      ('xs', 'gif'),
      ('md', 'webp'),
      ('md', 'gif'),
      ('hd', 'webp'),
      ('hd', 'gif'),
    ]);
    final feed = _firstRendition(file, const [
      ('md', 'gif'),
      ('hd', 'gif'),
      ('sm', 'gif'),
      ('md', 'webp'),
      ('hd', 'webp'),
    ]);
    if (preview == null || feed == null) return null;
    final still = _firstRendition(file, const [
      ('sm', 'jpg'),
      ('xs', 'jpg'),
      ('md', 'jpg'),
      ('hd', 'jpg'),
      ('sm', 'jpeg'),
      ('xs', 'jpeg'),
      ('md', 'jpeg'),
      ('hd', 'jpeg'),
      ('sm', 'png'),
      ('xs', 'png'),
      ('md', 'png'),
      ('hd', 'png'),
    ]);
    return RoomGif(
      id: id,
      previewUrl: preview.url,
      stillUrl: still?.url,
      url: feed.url,
      width: feed.width ?? preview.width,
      height: feed.height ?? preview.height,
      title: raw['title'] is String ? raw['title'] as String : '',
    );
  }

  static _GifRendition? _firstRendition(
    Map<String, dynamic> file,
    List<(String, String)> order,
  ) {
    for (final (size, format) in order) {
      final bucket = file[size];
      if (bucket is! Map<String, dynamic>) continue;
      final rendition = bucket[format];
      if (rendition is! Map<String, dynamic>) continue;
      final url = rendition['url'];
      final uri = url is String ? Uri.tryParse(url) : null;
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'static.klipy.com') {
        continue;
      }
      return _GifRendition(
        uri.toString(),
        _positiveInt(rendition['width']),
        _positiveInt(rendition['height']),
      );
    }
    return null;
  }

  static int? _positiveInt(Object? value) {
    final parsed = switch (value) {
      int number => number,
      num number => number.toInt(),
      String text => int.tryParse(text),
      _ => null,
    };
    return parsed != null && parsed > 0 ? parsed : null;
  }
}

class _GifRendition {
  const _GifRendition(this.url, this.width, this.height);

  final String url;
  final int? width;
  final int? height;
}
