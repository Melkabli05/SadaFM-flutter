import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/service_origin.dart';

/// The caller owns the injected HTTP client and token lifecycle.
/// No automatic retry of mutations, no logging of tokens or response content.
class ApiClient {
  ApiClient({
    required this.origin,
    required this.client,
    required this.accessToken,
    this.requestHeaders,
    this.allowLocalDevelopmentHttp = false,
  }) {
    if (!isSupportedServiceOrigin(
      origin,
      allowLocalDevelopmentHttp: allowLocalDevelopmentHttp,
    )) {
      throw ArgumentError(
        'Configure an HTTPS service origin or the explicit local proxy origin.',
      );
    }
  }
  final Uri origin;
  final http.Client client;
  final Future<String> Function() accessToken;
  final Future<Map<String, String>> Function(Uri uri, String method)?
  requestHeaders;
  final bool allowLocalDevelopmentHttp;

  Future<Map<String, String>> headersForRequest(Uri uri, String method) async {
    final provider = requestHeaders;
    if (provider != null) {
      final headers = await provider(uri, method.toUpperCase());
      if (!headers.keys.any((name) => name.toLowerCase() == 'authorization')) {
        throw StateError('Authentication required');
      }
      return headers;
    }

    final token = (await accessToken()).trim();
    if (token.isEmpty) throw StateError('Authentication required');
    return {'Authorization': 'Bearer $token'};
  }

  Future<ApiResponse> request(
    String method,
    List<String> segments, {
    Map<String, String>? query,
    Object? body,
    List<int>? bodyBytes,
    String? contentType,
    String? etag,
    bool mergePatch = false,
  }) async {
    if (body != null && bodyBytes != null) {
      throw ArgumentError('Provide a JSON body or raw bytes, not both.');
    }
    if (bodyBytes != null && (contentType == null || contentType.isEmpty)) {
      throw ArgumentError('Raw request bytes require a content type.');
    }
    if (segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
      throw ArgumentError('Invalid API path segment');
    }
    final uri = origin.replace(
      pathSegments: ['api', 'v1', ...segments],
      queryParameters: query,
    );
    final normalizedMethod = method.toUpperCase();
    final request = http.Request(normalizedMethod, uri)
      ..followRedirects = false;
    request.headers.addAll(await headersForRequest(uri, normalizedMethod));
    request.headers['Accept'] = 'application/json, application/problem+json';
    if (etag != null) request.headers['If-None-Match'] = etag;
    if (body != null) {
      request.headers['Content-Type'] = mergePatch
          ? 'application/merge-patch+json'
          : 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    } else if (bodyBytes != null) {
      request.headers['Content-Type'] = contentType!;
      request.bodyBytes = bodyBytes;
    }
    final response = await (() async => http.Response.fromStream(
      await client.send(request),
    ))().timeout(const Duration(seconds: 20));
    if (response.statusCode == 304 && method == 'GET' && etag != null) {
      return ApiResponse(
        response.statusCode,
        null,
        response.headers['etag'] ?? etag,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String? type;
      try {
        final content = jsonDecode(utf8.decode(response.bodyBytes));
        if (content is Map && content['type'] is String) {
          type = content['type'] as String;
        }
      } on FormatException {
        // A proxy can return a non-JSON error.
      }
      throw ApiFailure(response.statusCode, type);
    }
    final content = response.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));
    return ApiResponse(response.statusCode, content, response.headers['etag']);
  }
}

class ApiResponse {
  const ApiResponse(this.status, this.data, this.etag);
  final int status;
  final Object? data;
  final String? etag;
}

class ApiFailure implements Exception {
  const ApiFailure(this.status, [this.problemType]);
  final int status;
  final String? problemType;
  @override
  String toString() => 'API request failed ($status)';
}
