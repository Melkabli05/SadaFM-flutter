import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/api_client.dart';

class ServerEvent {
  const ServerEvent(this.name, this.data, this.id);
  final String name, data;
  final String? id;
}

Stream<ServerEvent> decodeEvents(Stream<List<int>> body) async* {
  final lines = body.transform(utf8.decoder).transform(const LineSplitter());
  final data = <String>[];
  String name = 'message';
  String? id;
  await for (final line in lines) {
    if (line.isEmpty) {
      if (data.isNotEmpty) yield ServerEvent(name, data.join('\n'), id);
      data.clear();
      name = 'message';
      continue;
    }
    final colon = line.indexOf(':');
    final field = colon == -1 ? line : line.substring(0, colon);
    var value = colon == -1 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    switch (field) {
      case 'data':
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
