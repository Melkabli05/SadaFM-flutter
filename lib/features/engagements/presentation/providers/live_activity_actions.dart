import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/engagements/data/engagement_api.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';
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

  Future<bool> openPoll(
    String question,
    String optionA,
    String optionB, {
    int? durationSeconds,
    bool? hideResultsUntilClose,
    bool? anonymous,
  }) => _launch(
    (roomId) => _api.openPoll(
      roomId,
      question,
      optionA,
      optionB,
      durationSeconds: durationSeconds,
      hideResultsUntilClose: hideResultsUntilClose,
      anonymous: anonymous,
    ),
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

  bool _currentActivity(String activityId, {bool manage = false}) {
    final current = _voice.joined;
    return current != null &&
        current.room.id == _voice.roomId &&
        current.activity?['id'] == activityId &&
        (!manage || current.canManage);
  }

  bool _currentPoll(String pollId, {bool manage = false}) {
    final current = _voice.joined;
    return current != null &&
        current.room.id == _voice.roomId &&
        current.poll?['id'] == pollId &&
        current.poll?['status'] == 'OPEN' &&
        (!manage || current.canManage);
  }

  Future<bool> vote(String pollId, String choice) {
    if (!_currentPoll(pollId) ||
        (choice != 'A' && choice != 'B') ||
        _voice.joined?.snapshot['engagement']?['myPollVote'] == choice) {
      return Future.value(false);
    }
    return _perform((roomId) => _voice.api.vote(roomId, pollId, choice));
  }

  Future<bool> closePoll(String pollId) => _currentPoll(pollId, manage: true)
      ? _perform((roomId) => _api.closeCurrentPoll(roomId, pollId))
      : Future.value(false);

  Future<bool> guess(String activityId, int choice) {
    if (!_currentActivity(activityId)) return Future.value(false);
    final room = _voice.joined!;
    final activity = room.activity!;
    final options = activity['options'] ?? activity['statements'];
    if (options is! List ||
        choice < 0 ||
        choice >= options.length ||
        activity['answerIndex'] != null ||
        activity['oddIndex'] != null ||
        activity['answerText'] != null ||
        room.snapshot['engagement']?['myGuess'] == choice) {
      return Future.value(false);
    }
    return _perform((roomId) => _api.guess(roomId, activityId, choice));
  }

  Future<bool> reveal(String activityId) => _currentActivity(activityId)
      ? _perform((roomId) => _api.reveal(roomId, activityId))
      : Future.value(false);

  Future<bool> nextTurn(
    String activityId, {
    int? expectedTurn,
    String? speakerUserId,
  }) {
    final room = _voice.joined;
    if (!_currentActivity(activityId) ||
        room == null ||
        (expectedTurn != null && room.activity?['turn'] != expectedTurn) ||
        (speakerUserId != null &&
            (!room.canManage ||
                !room.speakers.any(
                  (speaker) => speaker.id == speakerUserId,
                )))) {
      return Future.value(false);
    }
    return _perform(
      (roomId) => _api.nextTurn(
        roomId,
        activityId,
        expectedTurn: expectedTurn,
        speakerUserId: speakerUserId,
      ),
    );
  }

  Future<bool> advanceWordChain(String activityId) {
    final activity = _voice.joined?.activity;
    final remaining = activity?['wordChain']?['remainingCount'];
    return _currentActivity(activityId, manage: true) &&
            activity?['type'] == 'WORD_CHALLENGE' &&
            activity?['answerText'] != null &&
            remaining is int &&
            remaining > 0
        ? _perform((roomId) => _api.advanceWordChain(roomId, activityId))
        : Future.value(false);
  }

  Future<bool> stopWordChain(String activityId) =>
      _currentActivity(activityId, manage: true)
      ? _perform((roomId) => _api.stopWordChain(roomId, activityId))
      : Future.value(false);

  Future<bool> hint(String activityId) =>
      _currentActivity(activityId, manage: true) &&
          _voice.joined?.activity?['canRevealWordHint'] == true &&
          _voice.joined?.activity?['answerText'] == null
      ? _perform((roomId) => _api.hint(roomId, activityId))
      : Future.value(false);

  Future<bool> wordGuess(String guess, {String? activityId}) =>
      activityId != null && !_currentActivity(activityId)
      ? Future.value(false)
      : _perform(
          (roomId) => _api.wordGuess(roomId, guess, activityId: activityId),
        );

  Future<bool> storyLine(
    String text, {
    String? activityId,
    int? expectedTurn,
  }) =>
      (activityId != null && !_currentActivity(activityId)) ||
          (expectedTurn != null &&
              _voice.joined?.activity?['turn'] != expectedTurn)
      ? Future.value(false)
      : _perform(
          (roomId) => _api.storyLine(
            roomId,
            text,
            activityId: activityId,
            expectedTurn: expectedTurn,
          ),
        );

  Future<bool> completeStory(String activityId) {
    final room = _voice.joined;
    final activity = room?.activity;
    if (!_currentActivity(activityId) ||
        room?.isHost != true ||
        activity == null ||
        activity['type'] != 'FINISH_SENTENCE' ||
        ActivityStory(activity).completed ||
        ActivityStory(activity).lineCount < 1) {
      return Future.value(false);
    }
    return _perform((id) => _api.completeStory(id, activityId));
  }

  Future<bool> storyConsent(
    String activityId,
    String me,
    StoryConsent consent,
  ) {
    final activity = _voice.joined?.activity;
    if (!_currentActivity(activityId) ||
        activity == null ||
        activity['type'] != 'FINISH_SENTENCE') {
      return Future.value(false);
    }
    final story = ActivityStory(activity);
    if (!story.completed ||
        !story.isContributor(me) ||
        story.consentOf(me) == consent) {
      return Future.value(false);
    }
    // No identity in the payload: the authenticated backend owns the caller.
    return _perform((id) => _api.storyConsent(id, activityId, consent.code));
  }

  Future<bool> clearActivity(String activityId) =>
      _currentActivity(activityId, manage: true)
      ? _perform(_api.clearActivity)
      : Future.value(false);

  Future<bool> _perform(Future<Object?> Function(String roomId) action) =>
      _voice.perform((roomId) async {
        await action(roomId);
      });
}
