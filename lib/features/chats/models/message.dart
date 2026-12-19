const chatTextLimit = 1000;

class ChatMessage {
  const ChatMessage(
    this.text, {
    required this.mine,
    this.reply,
    this.createdAt,
  });
  final String text;
  final bool mine;
  final String? reply;
  final DateTime? createdAt;
}
