import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';

typedef DemoActivityResponse = ({int? choice, String answer, String draft});

class RoomSession {
  const RoomSession({
    this.room,
    this.muted = true,
    this.comments = const [],
    this.activities = const [],
    this.activityResponses = const {},
    this.previewScores = const {},
    this.activityStarts = const {},
    this.previewWordIndex = 0,
    this.previewWordHints = 0,
    this.previewWordMiss = false,
    this.previewWordSolved = false,
    this.previewStoryCompleted = false,
    this.previewStoryConsent,
    this.handRaised = false,
    this.invited = false,
    this.stageInviteExpiry,
    this.onStage = true,
    this.microMicInviteSeconds,
    this.microMicTurnSeconds,
    this.draft = '',
    this.replyToId,
    this.draftMentions = const [],
    this.deletedComments = const {},
    this.myReactions = const {},
  });
  final DemoRoom? room;
  final bool muted, handRaised, onStage, invited;
  final DateTime? stageInviteExpiry;
  final int? microMicInviteSeconds, microMicTurnSeconds;

  List<String> get speakers {
    final active = room;
    if (active == null) return const [];
    return {
      ...active.speakers.where((name) => name != active.viewer || onStage),
      if (onStage) active.viewer,
    }.toList();
  }

  List<String> get listeners {
    final active = room;
    if (active == null) return const [];
    return {
      if (!onStage) active.viewer,
      ...active.listeners.where((name) => name != active.viewer),
    }.toList();
  }

  String? get activePreviewSpeaker {
    final active = room?.previewSpeaker;
    return active != null &&
            speakers.contains(active) &&
            !(active == room?.viewer && muted)
        ? active
        : null;
  }

  bool get hasSeat => room != null && speakers.length < room!.maxStageSeats;
  bool get hasMicroMicInvitation => (microMicInviteSeconds ?? 0) > 0;
  bool get canRaiseHand =>
      room != null &&
      !onStage &&
      !invited &&
      !hasMicroMicInvitation &&
      !room!.canManage;
  bool get canJoinStage =>
      room != null && !onStage && hasSeat && (room!.canManage || invited);
  final List<DemoRoomComment> comments;
  final Set<String> deletedComments;
  final Map<String, String> myReactions;

  Iterable<DemoRoomComment> get visibleComments sync* {
    final seed = room?.seedComments ?? const <DemoRoomComment>[];
    for (final (index, comment) in seed.indexed) {
      final id = comment.id ?? 'seed-$index';
      if (!deletedComments.contains(id)) yield comment.withId(id);
    }
    yield* comments.where((comment) => !deletedComments.contains(comment.id));
  }

  final String draft;
  final String? replyToId;
  final List<RoomCommentMention> draftMentions;
  final List<DemoActivity> activities;
  final Map<DemoActivity, DemoActivityResponse> activityResponses;
  final Map<RoomStandingMode, int> previewScores;
  final Map<DemoActivity, int> activityStarts;

  RoomStandings get previewStandings =>
      RoomStandings.preview(room?.viewer ?? '', speakers, previewScores);

  static int? activityDuration(DemoActivity mode) => switch (mode) {
    DemoActivity.quiz || DemoActivity.wordClue => 15,
    DemoActivity.hotSeat || DemoActivity.twoTruths || DemoActivity.poll => 60,
    DemoActivity.storyChain => null,
  };

  final int previewWordIndex, previewWordHints;
  final bool previewWordMiss, previewWordSolved;
  final bool previewStoryCompleted;
  final StoryConsent? previewStoryConsent;

  /// A poll and a game can coexist; neither may silently replace an active one.
  List<DemoActivity> get startableActivities => room?.owned != true
      ? const []
      : [
          for (final candidate in DemoActivity.values)
            if (!activities.any(
              (active) =>
                  (active == DemoActivity.poll) ==
                  (candidate == DemoActivity.poll),
            ))
              candidate,
        ];

  DemoActivity? get activity => activities.firstOrNull;
  int? get activityChoice => activityResponses[activity]?.choice;
  String get activityAnswer => activityResponses[activity]?.answer ?? '';

  DemoActivityResponse responseFor(DemoActivity activity) =>
      activityResponses[activity] ?? (choice: null, answer: '', draft: '');

  RoomSession copyWith({
    DemoRoom? room,
    int? microMicInviteSeconds,
    int? microMicTurnSeconds,
    bool clearMicroMic = false,
    bool? muted,
    List<DemoRoomComment>? comments,
    List<DemoActivity>? activities,
    Map<DemoActivity, DemoActivityResponse>? activityResponses,
    Map<RoomStandingMode, int>? previewScores,
    Map<DemoActivity, int>? activityStarts,
    int? previewWordIndex,
    int? previewWordHints,
    bool? previewWordMiss,
    bool? previewWordSolved,
    bool clearPreviewWord = false,
    bool? previewStoryCompleted,
    StoryConsent? previewStoryConsent,
    bool clearPreviewStory = false,
    bool? handRaised,
    bool? invited,
    bool? onStage,
    String? draft,
    String? replyToId,
    bool clearReply = false,
    List<RoomCommentMention>? draftMentions,
    Set<String>? deletedComments,
    Map<String, String>? myReactions,
  }) => RoomSession(
    room: room ?? this.room,
    microMicInviteSeconds: clearMicroMic
        ? null
        : microMicInviteSeconds ?? this.microMicInviteSeconds,
    microMicTurnSeconds:
        microMicTurnSeconds ??
        (clearMicroMic ? null : this.microMicTurnSeconds),
    draft: draft ?? this.draft,
    replyToId: clearReply ? null : replyToId ?? this.replyToId,
    draftMentions: draftMentions ?? this.draftMentions,
    deletedComments: deletedComments ?? this.deletedComments,
    myReactions: myReactions ?? this.myReactions,
    muted: muted ?? this.muted,
    comments: comments ?? this.comments,
    activities: activities ?? this.activities,
    activityResponses: activityResponses ?? this.activityResponses,
    previewScores: previewScores ?? this.previewScores,
    activityStarts: activityStarts ?? this.activityStarts,
    previewWordIndex: clearPreviewWord
        ? 0
        : previewWordIndex ?? this.previewWordIndex,
    previewWordHints: clearPreviewWord
        ? 0
        : previewWordHints ?? this.previewWordHints,
    previewWordMiss: clearPreviewWord
        ? false
        : previewWordMiss ?? this.previewWordMiss,
    previewWordSolved: clearPreviewWord
        ? false
        : previewWordSolved ?? this.previewWordSolved,
    previewStoryCompleted: clearPreviewStory
        ? false
        : previewStoryCompleted ?? this.previewStoryCompleted,
    previewStoryConsent: clearPreviewStory
        ? null
        : previewStoryConsent ?? this.previewStoryConsent,
    handRaised: handRaised ?? this.handRaised,
    invited: invited ?? this.invited,
    stageInviteExpiry: invited == false ? null : stageInviteExpiry,
    onStage: onStage ?? this.onStage,
  );
}
