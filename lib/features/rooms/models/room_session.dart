import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';

class RoomSession {
  const RoomSession({
    this.room,
    this.muted = true,
    this.comments = const [],
    this.activity,
    this.handRaised = false,
    this.onStage = true,
    this.draft = '',
  });
  final DemoRoom? room;
  final bool muted, handRaised, onStage;
  final List<String> comments;
  final String draft;
  final DemoActivity? activity;
  RoomSession copyWith({
    bool? muted,
    List<String>? comments,
    DemoActivity? activity,
    bool clearActivity = false,
    bool? handRaised,
    bool? onStage,
    String? draft,
  }) => RoomSession(
    room: room,
    draft: draft ?? this.draft,
    muted: muted ?? this.muted,
    comments: comments ?? this.comments,
    activity: clearActivity ? null : activity ?? this.activity,
    handRaised: handRaised ?? this.handRaised,
    onStage: onStage ?? this.onStage,
  );
}
