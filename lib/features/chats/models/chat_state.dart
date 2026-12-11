import 'package:sadafm_mobile/features/chats/models/message.dart';

class ChatState {
  const ChatState({
    required this.messages,
    required this.unread,
    required this.requests,
    this.declined = const {},
    this.muted = const {},
  });
  final Map<String, List<ChatMessage>> messages;
  final Set<String> unread, requests, declined, muted;
  ChatState copyWith({
    Map<String, List<ChatMessage>>? messages,
    Set<String>? unread,
    Set<String>? requests,
    Set<String>? declined,
    Set<String>? muted,
  }) => ChatState(
    messages: messages ?? this.messages,
    unread: unread ?? this.unread,
    requests: requests ?? this.requests,
    declined: declined ?? this.declined,
    muted: muted ?? this.muted,
  );
}
