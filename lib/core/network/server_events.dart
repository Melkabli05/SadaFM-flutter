import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/api_client.dart';

class ServerEvent {
  const ServerEvent(this.name, this.data, this.id);
  final String name, data;
  final String? id;
}

// Room/notification events contain metadata, never binary audio. Bound both
// incomplete lines and multiline events before UTF-8 decoding/concatenation.
const _maxLineBytes = 256 * 1024;
const _maxEventBytes = 1024 * 1024;

Stream<(String, int)> _boundedLines(Stream<List<int>> body) async* {
  final buffer = BytesBuilder(copy: false);
  var skipLf = false;
  var first = true;
  await for (final chunk in body) {
    for (final byte in chunk) {
      if (skipLf) {
        skipLf = false;
        if (byte == 10) continue;
      }
      if (byte == 10 || byte == 13) {
        final bytes = buffer.takeBytes();
        var line = utf8.decode(bytes);
        // SSE allows exactly one initial UTF-8 BOM.
        if (!first &&
            bytes.length >= 3 &&
            bytes[0] == 0xef &&
            bytes[1] == 0xbb &&
            bytes[2] == 0xbf) {
          line = '\ufeff$line';
        }
        first = false;
        skipLf = byte == 13;
        yield (line, bytes.length);
      } else {
        if (buffer.length >= _maxLineBytes) {
          throw const FormatException('Event stream line exceeds limit');
        }
        buffer.addByte(byte);
      }
    }
  }
  // Validate a truncated final line, but never dispatch an incomplete event.
  if (buffer.isNotEmpty) utf8.decode(buffer.takeBytes());
}

Stream<ServerEvent> decodeEvents(Stream<List<int>> body) async* {
  final lines = _boundedLines(body);
  var dataBytes = 0;
  final data = <String>[];
  String name = 'message';
  String? id;
  await for (final (line, bytes) in lines) {
    if (line.isEmpty) {
      if (data.isNotEmpty) {
        yield ServerEvent(name.isEmpty ? 'message' : name, data.join('\n'), id);
      }
      data.clear();
      dataBytes = 0;
      name = 'message';
      continue;
    }
    final colon = line.indexOf(':');
    final field = colon == -1 ? line : line.substring(0, colon);
    var value = colon == -1 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    switch (field) {
      case 'data':
        dataBytes += bytes + 1;
        if (dataBytes > _maxEventBytes) {
          throw const FormatException('Event stream event exceeds limit');
        }
        data.add(value);
      case 'event':
        name = value;
      case 'id':
        if (!value.contains('\u0000')) id = value;
    }
  }
}

Stream<ServerEvent> openEvents(
  ApiClient api,
  http.Client transport,
  List<String> path, {
  String? lastId,
  Map<String, String?>? query,
  bool emitConnected = false,
}) async* {
  final queryParameters = {
    for (final entry in query?.entries ?? const <MapEntry<String, String?>>[])
      if (entry.value != null) entry.key: entry.value!,
  };
  final uri = api.origin.replace(
    pathSegments: ['api', 'v1', ...path],
    queryParameters: queryParameters.isEmpty ? null : queryParameters,
  );
  final req = http.Request('GET', uri)..followRedirects = false;
  req.headers.addAll(await api.headersForRequest(uri, 'GET'));
  req.headers.addAll({'Accept': 'text/event-stream', 'Last-Event-ID': ?lastId});
  final response = await transport
      .send(req)
      .timeout(const Duration(seconds: 20));
  if (response.statusCode != 200) throw ApiFailure(response.statusCode);
  if (response.headers['content-type']?.split(';').first.trim() !=
      'text/event-stream') {
    throw const FormatException('Expected an event stream');
  }
  if (emitConnected) yield const ServerEvent("connected", "", null);
  yield* decodeEvents(response.stream.timeout(const Duration(seconds: 65)));
}
