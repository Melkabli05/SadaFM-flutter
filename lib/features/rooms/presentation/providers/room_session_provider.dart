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
      handRaised: room.entry == DemoRoomEntry.handRaised,
      invited: room.entry == DemoRoomEntry.invited,
    );
  }

  void saveDraft(String value) {
    if (state.room != null) state = state.copyWith(draft: value);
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

  bool comment(String text) {
    final value = text.trim();
    if (state.room == null || value.isEmpty || value.characters.length > 500) {
      return false;
    }
    state = state.copyWith(
      comments: [...state.comments, DemoRoomComment(state.room!.viewer, value)],
      draft: '',
    );
    return true;
  }

  bool commentGif(RoomGif gif) {
    final room = state.room;
    if (room == null || !gif.isAsset) return false;
    state = state.copyWith(
      comments: [
        ...state.comments,
        DemoRoomComment(room.viewer, '', gif: gif),
      ],
    );
    return true;
  }

  void preview(DemoActivity activity) {
    if (state.room != null) state = state.copyWith(activity: activity);
  }

  void endPreview() => state = state.copyWith(clearActivity: true);
  void leave() => state = const RoomSession();
}
