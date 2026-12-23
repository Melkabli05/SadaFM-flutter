import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';

import 'dart:async';

import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/models/demo_word_clue.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';

final roomSessionProvider = NotifierProvider<RoomController, RoomSession>(
  RoomController.new,
);

class RoomController extends Notifier<RoomSession> {
  Timer? _microMicTimer, _stageInviteTimer;

  @override
  RoomSession build() {
    ref.onDispose(() {
      _microMicTimer?.cancel();
      _stageInviteTimer?.cancel();
    });
    return const RoomSession();
  }

  void join(DemoRoom room) {
    if (state.room?.id == room.id) return;
    _microMicTimer?.cancel();
    _stageInviteTimer?.cancel();
    final invited = room.entry == DemoRoomEntry.invited;
    state = RoomSession(
      room: room,
      onStage: room.startsOnStage,
      activities: room.initialActivities,
      activityStarts: {
        for (final game in room.initialActivities)
          game: DateTime.now().millisecondsSinceEpoch,
      },
      handRaised: room.entry == DemoRoomEntry.handRaised,
      invited: invited,
      stageInviteExpiry: invited
          ? DateTime.now().add(stageInvitationDuration)
          : null,
      microMicInviteSeconds: room.microMicPreview ? 45 : null,
    );
    if (invited) {
      _stageInviteTimer = Timer(stageInvitationDuration, declineInvite);
    }
    if (room.microMicPreview) _countDownMicroMic(invitation: true, seconds: 45);
  }

  void _countDownMicroMic({required bool invitation, required int seconds}) {
    _microMicTimer?.cancel();
    _microMicTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = (seconds - timer.tick).clamp(0, seconds);
      if (invitation) {
        state = state.copyWith(microMicInviteSeconds: left);
      } else {
        // Soft expiry never changes the preview seat or microphone state.
        state = state.copyWith(microMicTurnSeconds: left);
      }
      if (left <= 0) {
        timer.cancel();
        if (invitation) {
          _microMicTimer = Timer(const Duration(seconds: 5), () {
            state = state.copyWith(clearMicroMic: true);
          });
        }
      }
    });
  }

  void respondToPreviewMicroMic(bool accept) {
    final remaining = state.microMicInviteSeconds;
    if (remaining == null || remaining == 0 || state.onStage) return;
    if (accept && !state.hasSeat) return;
    _microMicTimer?.cancel();
    state = state.copyWith(
      onStage: accept,
      muted: true,
      handRaised: false,
      clearMicroMic: true,
      microMicTurnSeconds: accept ? 30 : null,
    );
    if (!accept) return;
    _countDownMicroMic(invitation: false, seconds: 30);
  }

  void extendPreviewMicroMic() {
    final remaining = state.microMicTurnSeconds;
    if (remaining == null || remaining > 5 || !state.onStage) return;
    final seconds = remaining + 30;
    state = state.copyWith(microMicTurnSeconds: seconds);
    _countDownMicroMic(invitation: false, seconds: seconds);
  }

  void savePreviewRoomSettings(
    String id,
    String title,
    String topic,
    int seats,
  ) {
    final room = state.room;
    if (room == null ||
        room.id != id ||
        !room.owned ||
        (seats != room.maxStageSeats && !const {8, 10, 12}.contains(seats)) ||
        seats < state.speakers.length ||
        title.trim().isEmpty) {
      throw StateError('Invalid preview room settings');
    }
    state = state.copyWith(room: room.withSettings(title, topic, seats));
  }

  void saveDraft(String value, {List<RoomCommentMention> mentions = const []}) {
    if (state.room != null &&
        (state.draft != value || !identical(state.draftMentions, mentions))) {
      state = state.copyWith(draft: value, draftMentions: mentions);
    }
  }

  void selectReply(String? id) {
    if (state.room == null ||
        (id != null &&
            !state.visibleComments.any((comment) => comment.id == id))) {
      return;
    }
    state = state.copyWith(replyToId: id, clearReply: id == null);
  }

  void toggleMic() {
    if (state.room != null && state.onStage) {
      state = state.copyWith(muted: !state.muted);
    }
  }

  void leaveStage() {
    if (state.room?.owned == false && state.onStage) {
      _microMicTimer?.cancel();
      state = state.copyWith(
        onStage: false,
        muted: true,
        handRaised: false,
        clearMicroMic: true,
      );
    }
  }

  void joinStage() {
    if (!state.canJoinStage) return;
    if (state.stageInviteExpiry?.isAfter(DateTime.now()) == false) return;
    _stageInviteTimer?.cancel();
    state = state.copyWith(
      onStage: true,
      muted: true,
      handRaised: false,
      invited: false,
    );
  }

  void declineInvite() {
    _stageInviteTimer?.cancel();
    if (state.invited) state = state.copyWith(invited: false);
  }

  void raiseHand() {
    if (state.canRaiseHand) {
      state = state.copyWith(handRaised: !state.handRaised);
    }
  }

  bool comment(String text, {List<RoomCommentMention> mentions = const []}) {
    final value = text.trim();
    if (state.room == null || value.isEmpty || value.characters.length > 500) {
      return false;
    }
    state = state.copyWith(
      comments: [
        ...state.comments,
        DemoRoomComment(
          state.room!.viewer,
          value,
          id: _nextCommentId,
          replyTo: state.replyToId,
          mentions: mentions,
        ),
      ],
      draft: '',
      clearReply: true,
      draftMentions: const [],
    );
    return true;
  }

  bool commentGif(RoomGif gif) {
    final room = state.room;
    if (room == null || !gif.isAsset) return false;
    state = state.copyWith(
      comments: [
        ...state.comments,
        DemoRoomComment(
          room.viewer,
          '',
          id: _nextCommentId,
          gif: gif,
          replyTo: state.replyToId,
        ),
      ],
      clearReply: true,
    );
    return true;
  }

  String get _nextCommentId => 'local-${state.comments.length}';

  bool addCorrection(String id, String corrected, String? tip) {
    final room = state.room;
    final original = state.visibleComments
        .where((comment) => comment.id == id)
        .firstOrNull;
    if (room == null ||
        original == null ||
        original.gif != null ||
        original.corrected != null ||
        corrected.isEmpty) {
      return false;
    }
    state = state.copyWith(
      comments: [
        ...state.comments,
        DemoRoomComment(
          room.viewer,
          original.text,
          id: _nextCommentId,
          corrected: corrected,
          tip: tip,
          replyTo: id,
        ),
      ],
    );
    return true;
  }

  void reactToComment(String id, String reaction) {
    if (!state.visibleComments.any((comment) => comment.id == id)) return;
    final reactions = {...state.myReactions};
    if (reactions[id] == reaction) {
      reactions.remove(id);
    } else {
      reactions[id] = reaction;
    }
    state = state.copyWith(myReactions: reactions);
  }

  void deleteComment(String id) {
    if (state.room?.owned != true ||
        !state.visibleComments.any((comment) => comment.id == id)) {
      return;
    }
    state = state.copyWith(
      deletedComments: {...state.deletedComments, id},
      clearReply: state.replyToId == id,
    );
  }

  void preview(DemoActivity activity) {
    if (!state.startableActivities.contains(activity)) return;
    state = state.copyWith(
      activities: [activity, ...state.activities],
      activityStarts: {
        ...state.activityStarts,
        activity: DateTime.now().millisecondsSinceEpoch,
      },
    );
  }

  // These responses are local preview state only, not service submissions.
  void chooseActivityAnswer(DemoActivity activity, int choice) {
    if (!state.activities.contains(activity) ||
        choice < 0 ||
        choice >= (activity == DemoActivity.poll ? 2 : 3)) {
      return;
    }
    if (activity != DemoActivity.poll &&
        activity != DemoActivity.quiz &&
        activity != DemoActivity.twoTruths) {
      return;
    }
    if (activity != DemoActivity.poll &&
        state.responseFor(activity).choice != null) {
      return;
    }
    _saveActivityResponse(activity, (choice: choice, answer: '', draft: ''));
    if (activity == DemoActivity.quiz || activity == DemoActivity.twoTruths) {
      // Offline preview uses the confirmed response and base scores only.
      // No speed or streak bonus is invented.
      _awardPreview(
        activity,
        choice == activity.correctChoice
            ? (activity == DemoActivity.quiz ? 60 : 65)
            : 0,
      );
    }
  }

  void saveActivityDraft(DemoActivity activity, String draft) {
    if (state.activities.contains(activity) &&
        state.responseFor(activity).answer.isEmpty) {
      _saveActivityResponse(activity, (choice: null, answer: '', draft: draft));
    }
  }

  void submitActivityAnswer(DemoActivity activity) {
    final response = state.responseFor(activity);
    final answer = response.draft.trim();
    if (!state.activities.contains(activity) ||
        response.answer.isNotEmpty ||
        answer.isEmpty ||
        answer.characters.length >
            (activity == DemoActivity.wordClue
                ? 120
                : activity == DemoActivity.storyChain
                ? 300
                : 200)) {
      return;
    }
    if (activity != DemoActivity.hotSeat &&
        activity != DemoActivity.storyChain &&
        activity != DemoActivity.wordClue) {
      return;
    }
    if (activity == DemoActivity.wordClue) {
      final solution = DemoWordClue.words[state.previewWordIndex];
      final solved = answer.toLowerCase() == solution;
      state = state.copyWith(
        previewWordMiss: !solved,
        previewWordSolved: solved,
        activityResponses: {
          ...state.activityResponses,
          activity: (choice: null, answer: solved ? solution : '', draft: ''),
        },
      );
      if (solved) {
        _awardPreview(
          activity,
          (100 - state.previewWordHints * 10).clamp(20, 100),
        );
      }
      return;
    }
    _saveActivityResponse(activity, (choice: null, answer: answer, draft: ''));
    if (activity == DemoActivity.storyChain ||
        activity == DemoActivity.hotSeat) {
      _awardPreview(activity, 20);
    }
  }

  void _awardPreview(DemoActivity activity, int points) {
    final mode = RoomStandingMode.forActivity(activity);
    final scores = {...state.previewScores};
    scores[RoomStandingMode.overall] =
        (scores[RoomStandingMode.overall] ?? 0) + points;
    if (mode != RoomStandingMode.overall) {
      scores[mode] = (scores[mode] ?? 0) + points;
    }
    state = state.copyWith(previewScores: scores);
  }

  bool get _canManagePreviewWord =>
      state.room?.owned == true &&
      state.activities.contains(DemoActivity.wordClue);

  void previewWordHint() {
    if (!_canManagePreviewWord ||
        state.responseFor(DemoActivity.wordClue).answer.isNotEmpty) {
      return;
    }
    final length = DemoWordClue.words[state.previewWordIndex].length;
    if (state.previewWordHints >= length - 1) return;
    state = state.copyWith(previewWordHints: state.previewWordHints + 1);
  }

  void revealPreviewWord() {
    if (!_canManagePreviewWord ||
        state.responseFor(DemoActivity.wordClue).answer.isNotEmpty) {
      return;
    }
    state = state.copyWith(
      previewWordMiss: false,
      previewWordSolved: false,
      activityResponses: {
        ...state.activityResponses,
        DemoActivity.wordClue: (
          choice: null,
          answer: DemoWordClue.words[state.previewWordIndex],
          draft: '',
        ),
      },
    );
  }

  void nextPreviewWord() {
    if (!_canManagePreviewWord ||
        state.responseFor(DemoActivity.wordClue).answer.isEmpty ||
        state.previewWordIndex >= DemoWordClue.words.length - 1) {
      return;
    }
    state = state.copyWith(
      previewWordIndex: state.previewWordIndex + 1,
      activityStarts: {
        ...state.activityStarts,
        DemoActivity.wordClue: DateTime.now().millisecondsSinceEpoch,
      },
      previewWordHints: 0,
      previewWordMiss: false,
      previewWordSolved: false,
      activityResponses: {...state.activityResponses}
        ..remove(DemoActivity.wordClue),
    );
  }

  void _saveActivityResponse(
    DemoActivity activity,
    DemoActivityResponse response,
  ) => state = state.copyWith(
    activityResponses: {...state.activityResponses, activity: response},
  );

  void finishPreviewStory() {
    if (state.room?.owned != true ||
        !state.activities.contains(DemoActivity.storyChain) ||
        state.responseFor(DemoActivity.storyChain).answer.isEmpty) {
      return;
    }
    state = state.copyWith(previewStoryCompleted: true);
  }

  void setPreviewStoryConsent(StoryConsent consent) {
    if (!state.previewStoryCompleted ||
        !state.activities.contains(DemoActivity.storyChain) ||
        state.responseFor(DemoActivity.storyChain).answer.isEmpty) {
      return;
    }
    state = state.copyWith(previewStoryConsent: consent);
  }

  void endPreview(DemoActivity activity) {
    if (state.room?.owned != true || !state.activities.contains(activity)) {
      return;
    }
    state = state.copyWith(
      activities: state.activities
          .where((active) => active != activity)
          .toList(),
      activityResponses: {...state.activityResponses}..remove(activity),
      activityStarts: {...state.activityStarts}..remove(activity),
      clearPreviewStory: activity == DemoActivity.storyChain,
      clearPreviewWord: activity == DemoActivity.wordClue,
    );
  }

  void leave() {
    _microMicTimer?.cancel();
    _stageInviteTimer?.cancel();
    state = const RoomSession();
  }
}
