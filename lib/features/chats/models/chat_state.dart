import 'package:sadafm_mobile/features/chats/models/message.dart';

class ChatState {
  const ChatState({
    required this.messages,
    required this.unread,
    required this.requests,
    this.declined = const {},
    this.muted = const {},
    this.pinned = const {},
    this.archived = const {},
    this.typing = const {},
    this.demoOutgoingRequests = const {},
  });

  final Map<String, List<ChatMessage>> messages;
  final Set<String> unread;
  final Set<String> requests;
  final Set<String> declined;
  final Set<String> muted;
  final Set<String> pinned;
  final Set<String> archived;
  final Set<String> typing;
  final Set<String> demoOutgoingRequests;

  int unreadCountFor(String id) {
    if (!unread.contains(id)) return 0;
    final list = messages[id] ?? const [];
    var count = 0;
    for (final m in list.reversed) {
      if (m.mine) break;
      if (!m.deleted) count++;
    }
    return count == 0 ? 1 : count;
  }

  ChatState copyWith({
    Map<String, List<ChatMessage>>? messages,
    Set<String>? unread,
    Set<String>? requests,
    Set<String>? declined,
    Set<String>? muted,
    Set<String>? pinned,
    Set<String>? archived,
    Set<String>? typing,
    Set<String>? demoOutgoingRequests,
  }) => ChatState(
    messages: messages ?? this.messages,
    unread: unread ?? this.unread,
    requests: requests ?? this.requests,
    declined: declined ?? this.declined,
    muted: muted ?? this.muted,
    pinned: pinned ?? this.pinned,
    archived: archived ?? this.archived,
    typing: typing ?? this.typing,
    demoOutgoingRequests: demoOutgoingRequests ?? this.demoOutgoingRequests,
  );
}
