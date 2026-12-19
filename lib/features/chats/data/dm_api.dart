import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';

/// Authenticated user-service DM contract; notifications remain separate.
class DmApi {
  const DmApi(this.http);
  final ApiClient http;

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

  Future<DmChanges> changes(String id, int after) async => DmChanges.fromJson(
    (await http.request(
          'GET',
          ['dm', 'conversations', id, 'changes'],
          query: {'afterSequence': '$after', 'size': '50'},
        )).data
        as Map<String, dynamic>,
  );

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

  Future<void> read(String id, String messageId) async => http.request(
    'POST',
    ['dm', 'conversations', id, 'read'],
    body: {'lastReadMessageId': messageId, 'shareReceipt': false},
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
