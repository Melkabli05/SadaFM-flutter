import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';

enum DemoRoomEntry { speaker, listener, handRaised, invited, moderator }

class DemoRoomComment {
  const DemoRoomComment(
    this.author,
    this.text, {
    this.id,
    this.replyTo,
    this.corrected,
    this.tip,
    this.gif,
    this.reactions = const {},
    this.mentions = const [],
  });
  final String author;
  final String text;
  final String? id, replyTo, corrected, tip;
  final Map<String, int> reactions;
  final List<RoomCommentMention> mentions;
  final RoomGif? gif;

  DemoRoomComment withId(String id) => this.id == id
      ? this
      : DemoRoomComment(
          author,
          text,
          id: id,
          replyTo: replyTo,
          corrected: corrected,
          tip: tip,
          gif: gif,
          reactions: reactions,
          mentions: mentions,
        );
}

class DemoRoom {
  const DemoRoom(
    this.id,
    this.title,
    this.language,
    this.host,
    this.count, {
    this.owned = false,
    this.entry = DemoRoomEntry.speaker,
    this.stageInviter,
    this.stageOccupancy,
    this.topic,
    this.nativeLanguage,
    this.maxStageSeats = 8,
    this.audience = const [],
    this.seedComments = const [],
    this.previewSpeaker,
    this.initialActivities = const [],
    this.microMicPreview = false,
  });
  final String id, title, language, host;
  final int count, maxStageSeats;
  final String? topic, nativeLanguage;
  final bool owned;
  final DemoRoomEntry entry;
  final String? stageInviter;
  final int? stageOccupancy;

  String get viewer => owned ? host : 'Jilali';
  bool get startsOnStage => entry == DemoRoomEntry.speaker;
  bool get canManage => owned || entry == DemoRoomEntry.moderator;
  final List<String> audience;
  final List<DemoRoomComment> seedComments;

  /// Scripted audio activity in the offline demo, never a microphone reading.
  final String? previewSpeaker;
  final List<DemoActivity> initialActivities;
  final bool microMicPreview;

  DemoRoom withSettings(String title, String topic, int seats) => DemoRoom(
    id,
    title,
    language,
    host,
    count,
    owned: owned,
    entry: entry,
    stageInviter: stageInviter,
    stageOccupancy: stageOccupancy,
    topic: topic,
    nativeLanguage: nativeLanguage,
    maxStageSeats: seats,
    audience: audience,
    seedComments: seedComments,
    previewSpeaker: previewSpeaker,
    initialActivities: initialActivities,
    microMicPreview: microMicPreview,
  );

  static const _speakerPool = [
    'Jilali',
    'Adam',
    'Nora',
    'Chadia',
    'Imane',
    'Omar',
    'Sarah',
    'Lina',
    'Negan',
    'Salma',
    'Youssef',
    'Meryem',
    'Karim',
  ];

  List<String> get speakers =>
      {
            if (startsOnStage || !owned) host,
            if (startsOnStage) viewer,
            ..._speakerPool.where((name) => name != viewer),
          }
          .take((stageOccupancy ?? (owned ? 1 : maxStageSeats)).clamp(0, count))
          .toList();

  static const _extraAudiencePool = [
    'Rania',
    'Hamza',
    'Amina',
    'Tarek',
    'Zineb',
    'Mehdi',
    'Hajar',
    'Sofia',
    'Bilal',
    'Yasmine',
    'Aya',
    'Nabil',
    'Malak',
    'Samir',
    'Leila',
    'Idris',
  ];

  List<String> get listeners {
    final onStage = speakers.toSet();
    return {
          if (!startsOnStage) viewer,
          ...audience,
          ..._speakerPool,
          ..._extraAudiencePool,
        }
        .where((name) => !onStage.contains(name))
        .take(count - onStage.length)
        .toList();
  }
}
