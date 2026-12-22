import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/engagements/data/engagement_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

final liveActivityActionsProvider =
    Provider.family<LiveActivityActions, LiveVoice>(
      (ref, voice) => LiveActivityActions(voice, EngagementApi(voice.api.http)),
    );

class LiveActivityActions {
  const LiveActivityActions(this._voice, this._api);

  final LiveVoice _voice;
  final EngagementApi _api;

  Future<bool> start(Map<String, Object> fields) =>
      _launch((roomId) => _api.start(roomId, fields), poll: false);

  Future<bool> openPoll(String question, String optionA, String optionB) =>
      _launch(
        (roomId) => _api.openPoll(roomId, question, optionA, optionB),
        poll: true,
      );

  Future<bool> _launch(
    Future<Object?> Function(String roomId) action, {
    required bool poll,
  }) {
    final current = _voice.joined;
    if (current == null ||
        !(poll ? current.canOpenPoll : current.canStartGame) ||
        current.room.id != _voice.roomId) {
      return Future.value(false);
    }
    return _perform(action);
  }

  Future<bool> closePoll(String pollId) =>
      _perform((roomId) => _api.closeCurrentPoll(roomId, pollId));

  Future<bool> guess(String activityId, int choice) =>
      _perform((roomId) => _api.guess(roomId, activityId, choice));

  Future<bool> reveal(String activityId) =>
      _perform((roomId) => _api.reveal(roomId, activityId));

  Future<bool> nextTurn(String activityId) =>
      _perform((roomId) => _api.nextTurn(roomId, activityId));

  Future<bool> advanceWordChain(String activityId) =>
      _perform((roomId) => _api.advanceWordChain(roomId, activityId));

  Future<bool> stopWordChain(String activityId) =>
      _perform((roomId) => _api.stopWordChain(roomId, activityId));

  Future<bool> hint(String activityId) =>
      _perform((roomId) => _api.hint(roomId, activityId));

  Future<bool> wordGuess(String guess) =>
      _perform((roomId) => _api.wordGuess(roomId, guess));

  Future<bool> storyLine(String text) =>
      _perform((roomId) => _api.storyLine(roomId, text));

  Future<bool> clearActivity() => _perform(_api.clearActivity);

  Future<bool> _perform(Future<Object?> Function(String roomId) action) =>
      _voice.perform((roomId) async {
        await action(roomId);
      });
}
