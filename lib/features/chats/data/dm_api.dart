import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as transport;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';

/// Authenticated user-service DM contract; notifications remain separate.
class DmApi {
  const DmApi(this.http, {this.mediaClient = transport.Client.new});
  final ApiClient http;
  final transport.Client Function() mediaClient;

  Future<int> unread() async =>
      ((await http.request('GET', ['dm', 'unread-count'])).data
              as Map<String, dynamic>)['unreadConversations']
          as int;

  Future<DmPage<DmConversation>> inbox(DmInboxTab tab, String? cursor) async =>
      DmPage.fromJson(
        (await http.request(
          'GET',
          ['dm', 'conversations'],
          query: {
            'tab': tab.name.toUpperCase(),
            'size': '20',
            'cursor': ?cursor,
          },
        )).data,
        DmConversation.fromJson,
      );

  Future<DmConversation> conversation(String id) async =>
      DmConversation.fromJson(
        (await http.request('GET', ['dm', 'conversations', id])).data
            as Map<String, dynamic>,
      );

  Future<DmConversation> open(String peerId) async => DmConversation.fromJson(
    (await http.request('POST', ['dm', 'conversations', peerId])).data
        as Map<String, dynamic>,
  );

  Future<Map<String, DmPeer>> peers(Iterable<String> ids) async {
    final unique = ids.toSet();
    if (unique.isEmpty) return {};
    final response = await http.request(
      'POST',
      ['users', 'batch'],
      body: {'ids': unique.toList()},
    );
    return {
      for (final data in (response.data as List).cast<Map<String, dynamic>>())
        data['id'] as String: DmPeer.fromJson(data),
    };
  }

  Future<DmPage<DmMessage>> messages(String id, {String? cursor}) async =>
      DmPage.fromJson(
        (await http.request(
          'GET',
          ['dm', 'conversations', id, 'messages'],
          query: {'size': '30', 'direction': 'OLDER', 'cursor': ?cursor},
        )).data,
        DmMessage.fromJson,
      );

  Future<DmMessageContext> messageContext(String id, String messageId) async {
    final window = DmMessageContext.fromJson(
      (await http.request(
            'GET',
            ['dm', 'conversations', id, 'messages', messageId, 'context'],
            query: {'limitPerSide': '15'},
          )).data
          as Map<String, dynamic>,
    );
    if (window.anchorId != messageId ||
        !window.items.any((message) => message.id == messageId) ||
        window.items.any((message) => message.conversationId != id)) {
      throw const FormatException('Invalid message context');
    }
    return window;
  }

  Future<DmChanges> changes(String id, int after) async => DmChanges.fromJson(
    (await http.request(
          'GET',
          ['dm', 'conversations', id, 'changes'],
          query: {'afterSequence': '$after', 'size': '50'},
        )).data
        as Map<String, dynamic>,
  );

  /// Storage grants are server-authorized and short-lived. Signed URLs are
  /// never passed through the authenticated service client or persisted.
  Uri _grantUrl(Object? url, Object? expiry) {
    final uri = Uri.tryParse(url is String ? url : '');
    final expires = DateTime.tryParse(expiry is String ? expiry : '');
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        expires == null ||
        !expires.isAfter(DateTime.now())) {
      throw const FormatException('Invalid or expired media grant');
    }
    return uri;
  }

  Future<DmDraft> uploadVoice(String id, DmDraft draft) async {
    if (draft.mediaObjectKey != null) return draft;
    final note = draft.voiceNote!;
    final grant =
        (await http.request(
              'POST',
              ['dm', 'conversations', id, 'voice-notes', 'upload-url'],
              body: {
                'contentType': DmVoiceNote.contentType,
                'sizeBytes': note.bytes.length,
                'durationMs': note.durationMs,
              },
            )).data
            as Map<String, dynamic>;
    final key = grant['mediaObjectKey'];
    if (grant['conversationId'] != id ||
        key is! String ||
        !key.startsWith('dm-voice/$id/')) {
      throw const FormatException('Invalid voice note grant');
    }
    final uri = _grantUrl(grant['uploadUrl'], grant['expiresAt']);
    final client = mediaClient();
    try {
      final request = transport.Request('PUT', uri)
        ..followRedirects = false
        ..headers['Content-Type'] = DmVoiceNote.contentType
        ..bodyBytes = note.bytes;
      await (() async {
        final response = await client.send(request);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw ApiFailure(response.statusCode);
        }
        await response.stream.drain<void>();
      })().timeout(const Duration(seconds: 30));
    } finally {
      client.close();
    }
    return draft.withUploadedVoice(key);
  }

  Future<Uint8List> voicePlayback(String messageId) async {
    final grant =
        (await http.request('GET', [
              'dm',
              'messages',
              messageId,
              'media-url',
            ])).data
            as Map<String, dynamic>;
    if (grant['messageId'] != messageId) {
      throw const FormatException('Invalid voice playback grant');
    }
    final uri = _grantUrl(grant['playbackUrl'], grant['expiresAt']);
    final client = mediaClient();
    try {
      return await (() async {
        final response = await client.send(
          transport.Request('GET', uri)..followRedirects = false,
        );
        if (response.statusCode != 200) throw ApiFailure(response.statusCode);
        if ((response.contentLength ?? 0) > DmVoiceNote.maxBytes) {
          throw const FormatException('Invalid voice note size');
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          if (bytes.length + chunk.length > DmVoiceNote.maxBytes) {
            throw const FormatException('Invalid voice note size');
          }
          bytes.add(chunk);
        }
        if (bytes.isEmpty) throw const FormatException('Empty voice note');
        return bytes.takeBytes();
      })().timeout(const Duration(seconds: 30));
    } finally {
      client.close();
    }
  }

  Future<DmMessage> send(String id, DmDraft draft) async => DmMessage.fromJson(
    (await http.request(
          'POST',
          ['dm', 'conversations', id, 'messages'],
          body: {
            'clientMsgId': draft.clientMsgId!,
            'kind': draft.kind,
            if (draft.kind == 'TEXT') 'body': draft.text,
            if (draft.kind == 'CORRECTION') 'correctedBody': draft.text,
            if (draft.kind == 'GIF') 'mediaUrl': draft.text,
            if (draft.kind == 'VOICE_NOTE') ...{
              'mediaObjectKey': draft.mediaObjectKey!,
              'voiceDurationMs': draft.voiceDurationMs!,
              'voiceCodec': DmVoiceNote.codec,
            },
            'replyToMessageId': ?draft.replyTo,
          },
        )).data
        as Map<String, dynamic>,
  );

  Future<void> requestDecision(String id, {required bool accept}) async =>
      http.request('POST', [
        'dm',
        'conversations',
        id,
        accept ? 'accept' : 'decline',
      ]);

  Future<void> read(
    String id,
    String messageId, {
    bool shareReceipt = false,
  }) async => http.request(
    'POST',
    ['dm', 'conversations', id, 'read'],
    body: {'lastReadMessageId': messageId, 'shareReceipt': shareReceipt},
  );

  Future<void> typing(String id) async =>
      http.request('POST', ['dm', 'conversations', id, 'typing']);

  Future<DmMessage> edit(String id, String text) async => DmMessage.fromJson(
    (await http.request(
          'PATCH',
          ['dm', 'messages', id],
          body: {'body': text},
        )).data
        as Map<String, dynamic>,
  );

  Future<void> remove(String id, {required bool everyone}) async =>
      http.request(
        'DELETE',
        ['dm', 'messages', id],
        query: {'scope': everyone ? 'EVERYONE' : 'SELF'},
      );

  Future<void> react(String threadId, String messageId, String? emoji) async =>
      http.request(emoji == null ? 'DELETE' : 'PUT', [
        'dm',
        'conversations',
        threadId,
        'messages',
        messageId,
        'reaction',
      ], body: emoji == null ? null : {'emoji': emoji});

  Future<void> report(String id, String reason) async => http.request(
    'POST',
    ['dm', 'messages', id, 'report'],
    body: {'reason': reason},
  );

  Future<void> mute(String id, DateTime? until) async => http.request(
    'PATCH',
    ['dm', 'conversations', id, 'mute'],
    body: {'mutedUntil': until?.toUtc().toIso8601String()},
  );

  Future<void> archive(String id, bool archived) async => http.request(
    archived ? 'POST' : 'DELETE',
    ['dm', 'conversations', id, 'archive'],
  );
}
