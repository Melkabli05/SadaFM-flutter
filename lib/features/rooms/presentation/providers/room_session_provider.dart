import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';

final roomSessionProvider = NotifierProvider<RoomController, RoomSession>(
  RoomController.new,
);

class RoomController extends Notifier<RoomSession> {
  @override
  RoomSession build() => const RoomSession();
  void join(DemoRoom room) {
    if (state.room?.id == room.id) return;
    state = RoomSession(
      room: room,
      onStage: room.startsOnStage,
      activity: room.initialActivity,
      handRaised: room.entry == DemoRoomEntry.handRaised,
      invited: room.entry == DemoRoomEntry.invited,
    );
  }

  void saveDraft(String value, {List<RoomCommentMention> mentions = const []}) {
    if (state.room != null &&
        (state.draft != value || !identical(state.draftMentions, mentions))) {
      state = state.copyWith(draft: value, draftMentions: mentions);
    }
  }

  void toggleMic() {
    if (state.room != null && state.onStage) {
      state = state.copyWith(muted: !state.muted);
    }
  }

  void leaveStage() {
    if (state.room?.owned == false && state.onStage) {
      state = state.copyWith(onStage: false, muted: true, handRaised: false);
    }
  }

  void joinStage() {
    if (state.onStage || !state.hasSeat) return;
    if (state.room?.canManage != true && !state.invited) return;
    state = state.copyWith(
      onStage: true,
      muted: true,
      handRaised: false,
      invited: false,
    );
  }

  void declineInvite() {
    if (state.invited) state = state.copyWith(invited: false);
  }

  void raiseHand() {
    if (state.room != null &&
        !state.onStage &&
        !state.invited &&
        !state.room!.canManage) {
      state = state.copyWith(handRaised: !state.handRaised);
    }
  }

  bool comment(
    String text, {
    String? replyTo,
    List<RoomCommentMention> mentions = const [],
  }) {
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
          replyTo: replyTo,
          mentions: mentions,
        ),
      ],
      draft: '',
      draftMentions: const [],
    );
    return true;
  }

  bool commentGif(RoomGif gif, {String? replyTo}) {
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
          replyTo: replyTo,
        ),
      ],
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
    state = state.copyWith(deletedComments: {...state.deletedComments, id});
  }

  void preview(DemoActivity activity) {
    if (state.room?.owned == true) {
      state = state.copyWith(activity: activity, resetActivityResponse: true);
    }
  }

  // These responses are local preview state only, not service submissions.
  void chooseActivityAnswer(DemoActivity activity, int choice) {
    if (state.activity != activity ||
        choice < 0 ||
        choice >= (activity == DemoActivity.poll ? 2 : 3))
      return;
    if (activity != DemoActivity.poll &&
        activity != DemoActivity.quiz &&
        activity != DemoActivity.twoTruths)
      return;
    if (activity != DemoActivity.poll && state.activityChoice != null) return;
    state = state.copyWith(activityChoice: choice);
  }

  void saveActivityDraft(DemoActivity activity, String draft) {
    if (state.activity == activity && state.activityAnswer.isEmpty) {
      state = state.copyWith(activityDraft: draft);
    }
  }

  void submitActivityAnswer(DemoActivity activity) {
    final answer = state.activityDraft.trim();
    if (state.activity != activity ||
        state.activityAnswer.isNotEmpty ||
        answer.isEmpty ||
        answer.characters.length > 200)
      return;
    if (activity != DemoActivity.hotSeat &&
        activity != DemoActivity.storyChain &&
        activity != DemoActivity.wordClue)
      return;
    state = state.copyWith(activityAnswer: answer, activityDraft: '');
  }

  void endPreview() {
    if (state.room?.owned == true) state = state.copyWith(clearActivity: true);
  }

  void leave() => state = const RoomSession();
}
