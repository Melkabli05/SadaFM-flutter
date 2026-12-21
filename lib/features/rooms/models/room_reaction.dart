const roomReactionEmojis = <String, String>{
  'THUMBS_UP': '👍',
  'HEART': '❤️',
  'LAUGH': '😂',
  'CLAP': '👏',
  'FIRE': '🔥',
  'PARTY': '🎉',
  'SMILE': '😊',
  'SPARKLES': '✨',
  'WOW': '😮',
  'THANKS': '🙏',
};

class RoomReactionBurst {
  const RoomReactionBurst(this.id, this.userId, this.reaction, this.emoji);
  final int id;
  final String userId, reaction, emoji;
}
