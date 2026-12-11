class ChatMessage {
  const ChatMessage(this.text, {required this.mine, this.reply});
  final String text;
  final bool mine;
  final String? reply;
}
