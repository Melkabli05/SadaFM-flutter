import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';

class RoomSession {
  const RoomSession({
    this.room,
    this.muted = true,
    this.comments = const [],
    this.activity,
    this.activityChoice,
    this.activityAnswer = '',
    this.activityDraft = '',
    this.handRaised = false,
    this.invited = false,
    this.onStage = true,
    this.draft = '',
    this.draftMentions = const [],
    this.deletedComments = const {},
    this.myReactions = const {},
  });
  final DemoRoom? room;
  final bool muted, handRaised, onStage, invited;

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

  bool get hasSeat => room != null && speakers.length < room!.maxStageSeats;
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
  final List<RoomCommentMention> draftMentions;
  final DemoActivity? activity;
  final int? activityChoice;
  final String activityAnswer, activityDraft;
  RoomSession copyWith({
    bool? muted,
    List<DemoRoomComment>? comments,
    DemoActivity? activity,
    bool clearActivity = false,
    bool resetActivityResponse = false,
    int? activityChoice,
    String? activityAnswer,
    String? activityDraft,
    bool? handRaised,
    bool? invited,
    bool? onStage,
    String? draft,
    List<RoomCommentMention>? draftMentions,
    Set<String>? deletedComments,
    Map<String, String>? myReactions,
  }) => RoomSession(
    room: room,
    draft: draft ?? this.draft,
    draftMentions: draftMentions ?? this.draftMentions,
    deletedComments: deletedComments ?? this.deletedComments,
    myReactions: myReactions ?? this.myReactions,
    muted: muted ?? this.muted,
    comments: comments ?? this.comments,
    activity: clearActivity ? null : activity ?? this.activity,
    activityChoice: clearActivity || resetActivityResponse
        ? null
        : activityChoice ?? this.activityChoice,
    activityAnswer: clearActivity || resetActivityResponse
        ? ''
        : activityAnswer ?? this.activityAnswer,
    activityDraft: clearActivity || resetActivityResponse
        ? ''
        : activityDraft ?? this.activityDraft,
    handRaised: handRaised ?? this.handRaised,
    invited: invited ?? this.invited,
    onStage: onStage ?? this.onStage,
  );
}
