const chatTextLimit = 1000;

class ChatRoomShare {
  const ChatRoomShare({
    required this.roomId,
    required this.title,
    required this.language,
    required this.host,
    required this.participantCount,
  });

  final String roomId;
  final String title;
  final String language;
  final String host;
  final int participantCount;
}

class ChatMessage {
  const ChatMessage(
    this.text, {
    required this.mine,
    this.id,
    this.reply,
    this.replyId,
    this.createdAt,
    this.reaction,
    this.correction,
    this.correctionOriginal,
    this.correctionTip,
    this.correctionStatus = 'pending',
    this.edited = false,
    this.deleted = false,
    this.seen = false,
    this.roomShare,
  });

  final String? id;
  final String text;
  final bool mine;
  final String? reply;
  final String? replyId;
  final DateTime? createdAt;

  /// One reaction emoji per user/message (mirrors Angular web & DM spec).
  final String? reaction;

  /// Gentle inline language correction suggested for this message.
  final String? correction;

  /// Original phrase/sentence being corrected (used for word-level diff).
  final String? correctionOriginal;

  /// Optional learner-friendly grammar/usage tip.
  final String? correctionTip;

  /// One of: 'pending', 'accepted', 'dismissed'.
  final String correctionStatus;

  final bool edited;
  final bool deleted;
  final bool seen;

  /// Optional live room share / invitation embedded in the conversation.
  final ChatRoomShare? roomShare;

  ChatMessage copyWith({
    String? id,
    String? text,
    bool? mine,
    String? reply,
    String? replyId,
    DateTime? createdAt,
    String? reaction,
    bool clearReaction = false,
    String? correction,
    String? correctionOriginal,
    String? correctionTip,
    String? correctionStatus,
    bool clearCorrection = false,
    bool? edited,
    bool? deleted,
    bool? seen,
    ChatRoomShare? roomShare,
  }) => ChatMessage(
    text ?? this.text,
    id: id ?? this.id,
    mine: mine ?? this.mine,
    reply: reply ?? this.reply,
    replyId: replyId ?? this.replyId,
    createdAt: createdAt ?? this.createdAt,
    reaction: clearReaction ? null : (reaction ?? this.reaction),
    correction: clearCorrection ? null : (correction ?? this.correction),
    correctionOriginal: clearCorrection
        ? null
        : (correctionOriginal ?? this.correctionOriginal),
    correctionTip: clearCorrection
        ? null
        : (correctionTip ?? this.correctionTip),
    correctionStatus: clearCorrection
        ? 'pending'
        : (correctionStatus ?? this.correctionStatus),
    edited: edited ?? this.edited,
    deleted: deleted ?? this.deleted,
    seen: seen ?? this.seen,
    roomShare: roomShare ?? this.roomShare,
  );
}
