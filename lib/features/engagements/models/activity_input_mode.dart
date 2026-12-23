import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

/// Contextual text actions are available only for the current confirmed round.
enum ActivityInputMode {
  word(120),
  story(300),
  hotSeat(200); // Local preview practice only; live Hot Seat is voice-first.

  const ActivityInputMode(this.limit);
  final int limit;

  static ActivityInputMode? forRoom(JoinedRoom room, String me) {
    final activity = room.activity;
    if (activity == null || room.chatMuted) return null;
    if (activity['type'] == 'FINISH_SENTENCE' &&
        activity['status'] != 'COMPLETED' &&
        room.activityTurnUserId == me &&
        room.role != 'LISTENER' &&
        activity['storyLineSubmitted'] != true) {
      return story;
    }
    if (activity['type'] == 'WORD_CHALLENGE' &&
        activity['authorId'] != me &&
        activity['answerText'] == null) {
      final guesses = activity['wordGuesses'];
      if (guesses is List &&
          guesses.whereType<Map>().any(
            (guess) => guess['userId'] == me && guess['result'] == 'solved',
          )) {
        return null;
      }
      return word;
    }
    return null;
  }
}
