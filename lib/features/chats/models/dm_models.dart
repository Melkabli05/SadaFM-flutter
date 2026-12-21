import 'dart:math';
import 'dart:typed_data';

enum DmInboxTab { primary, requests, archived }

/// Public discovery context for the current navigation only.
class DmGreetingEntry {
  DmGreetingEntry(this.peerId, Iterable<String> spokenLanguages)
    : spokenLanguages = List.unmodifiable(spokenLanguages);

  final String peerId;
  final List<String> spokenLanguages;
}

class DmPage<T> {
  const DmPage(this.items, this.nextCursor, {this.sequence});
  final List<T> items;
  final String? nextCursor;
  final int? sequence;

  factory DmPage.fromJson(
    Object? json,
    T Function(Map<String, dynamic>) parse,
  ) {
    final data = json as Map<String, dynamic>;
    return DmPage(
      (data['items'] as List).cast<Map<String, dynamic>>().map(parse).toList(),
      data['hasMore'] == true ? data['nextCursor'] as String? : null,
      sequence: data['sequence'] as int?,
    );
  }
}

class DmPeer {
  DmPeer.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['displayName'] as String,
      username = json['username'] as String?,
      avatar = json['avatarUrl'] as String?;
  final String id, name;
  final String? username, avatar;
}

class DmConversation {
  DmConversation.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      peerId = json['peerId'] as String,
      state = json['state'] as String,
      incomingRequest = json['incomingRequest'] as bool,
      preview = json['lastMessagePreview'] as String?,
      lastMessageKind = json['lastMessageKind'] as String?,
      lastMessageAt = DateTime.parse(json['lastMessageAt'] as String),
      muted = json['muted'] as bool,
      archived = json['archived'] as bool,
      unreadCount = json['unreadCount'] as int,
      lastReadMessageId = json['lastReadMessageId'] as String?;
  final String id, peerId, state;
  final String? preview, lastMessageKind, lastReadMessageId;
  final DateTime lastMessageAt;
  final bool incomingRequest, muted, archived;
  final int unreadCount;

  bool get active => state == 'ACTIVE';
  bool get pending => state == 'PENDING_REQUEST';
  bool get canCompose => active || (pending && !incomingRequest);
}

class DmMessage {
  DmMessage.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      conversationId = json['conversationId'] as String,
      senderId = json['senderId'] as String,
      clientMsgId = json['clientMsgId'] as String,
      kind = json['kind'] as String,
      body = json['body'] as String?,
      correctedBody = json['correctedBody'] as String?,
      mediaUrl = json['mediaUrl'] as String?,
      hasVoiceNote = json['hasVoiceNote'] == true,
      voiceDurationMs = json['voiceDurationMs'] as int?,
      createdAt = DateTime.parse(json['createdAt'] as String),
      edited = json['editedAt'] != null,
      deleted = json['deleted'] as bool,
      reply = json['reply'] is Map<String, dynamic>
          ? DmReply.fromJson(json['reply'] as Map<String, dynamic>)
          : null,
      invitation = json['invitation'] is Map<String, dynamic>
          ? DmInvitation.fromJson(json['invitation'] as Map<String, dynamic>)
          : null,
      reactions = [
        for (final item in (json['reactions'] as List? ?? []))
          (userId: item['userId'] as String, emoji: item['emoji'] as String),
      ];
  final String id, conversationId, senderId, clientMsgId, kind;
  final String? body, correctedBody, mediaUrl;
  final DateTime createdAt;
  final bool edited, deleted, hasVoiceNote;
  final int? voiceDurationMs;
  final DmReply? reply;
  final DmInvitation? invitation;
  final List<({String userId, String emoji})> reactions;
}

/// A bounded history window around an authorized message, oldest first.
class DmMessageContext {
  DmMessageContext.fromJson(Map<String, dynamic> json)
    : anchorId = json['anchorMessageId'] as String,
      items = (json['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(DmMessage.fromJson)
          .toList(growable: false),
      hasOlder = json['hasOlder'] as bool,
      hasNewer = json['hasNewer'] as bool;
  final String anchorId;
  final List<DmMessage> items;
  final bool hasOlder, hasNewer;
}

class DmReply {
  DmReply.fromJson(Map<String, dynamic> json)
    : messageId = json['messageId'] as String,
      snippet = json['snippet'] as String?,
      deleted = json['deleted'] as bool;
  final String messageId;
  final String? snippet;
  final bool deleted;
}

class DmInvitation {
  DmInvitation.fromJson(Map<String, dynamic> json)
    : roomId = json['roomId'] as String,
      title = json['title'] as String,
      targetLanguage = json['targetLanguage'] as String;
  final String roomId, title, targetLanguage;
}

class DmChanges {
  DmChanges.fromJson(Map<String, dynamic> json)
    : sequence = json['nextSequence'] as int,
      hasMore = json['hasMore'] as bool,
      resetRequired = json['resetRequired'] as bool,
      hiddenIds = {
        for (final row in json['items'] as List)
          if (row['kind'] == 'DM_MESSAGE_HIDDEN' && row['messageId'] is String)
            row['messageId'] as String,
      },
      updates = (json['updates'] as List)
          .cast<Map<String, dynamic>>()
          .map(DmMessage.fromJson)
          .toList();
  final int sequence;
  final bool hasMore, resetRequired;
  final Set<String> hiddenIds;
  final List<DmMessage> updates;
}

/// Recorded locally as AAC-LC in an MPEG-4 container. Bytes remain account-scoped
/// in memory only until upload succeeds, then the immutable media key is retried.
class DmVoiceNote {
  DmVoiceNote(Uint8List bytes, this.durationMs)
    : bytes = Uint8List.fromList(bytes) {
    if (bytes.isEmpty ||
        bytes.length > maxBytes ||
        durationMs <= 0 ||
        durationMs > maxDurationMs) {
      throw const FormatException('Invalid voice note');
    }
  }
  static const maxBytes = 5 * 1024 * 1024;
  static const maxDurationMs = 120000;
  static const contentType = 'audio/mp4';
  static const codec = 'aac';
  final Uint8List bytes;
  final int durationMs;
}

/// A retry must retain both the generated ID and exactly the same payload.
class DmDraft {
  const DmDraft({
    this.text = '',
    this.replyTo,
    this.replyPreview,
    this.clientMsgId,
    this.inviteRoomId,
    this.kind = 'TEXT',
    this.voiceNote,
    this.mediaObjectKey,
    this.voiceDurationMs,
  });
  final String text;
  final String? replyTo, replyPreview, clientMsgId, inviteRoomId;
  final String kind;
  final DmVoiceNote? voiceNote;
  final String? mediaObjectKey;
  final int? voiceDurationMs;
  bool get needsRetry => clientMsgId != null;
  bool get hasContent =>
      text.trim().isNotEmpty ||
      inviteRoomId != null ||
      voiceNote != null ||
      mediaObjectKey != null;

  DmDraft withUploadedVoice(String key) => DmDraft(
    kind: 'VOICE_NOTE',
    clientMsgId: clientMsgId,
    replyTo: replyTo,
    replyPreview: replyPreview,
    mediaObjectKey: key,
    voiceDurationMs: voiceNote?.durationMs ?? voiceDurationMs,
  );

  DmDraft freeze() => DmDraft(
    text: text.trim(),
    replyTo: replyTo,
    replyPreview: replyPreview,
    clientMsgId: clientMsgId ?? newDmClientId(),
    inviteRoomId: inviteRoomId,
    kind: kind,
    voiceNote: voiceNote,
    mediaObjectKey: mediaObjectKey,
    voiceDurationMs: voiceDurationMs,
  );
}

String newDmClientId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
