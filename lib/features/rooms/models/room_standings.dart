import 'package:sadafm_mobile/features/engagements/models/activity.dart';

/// Ranks and points are supplied by the live service, never calculated locally.
enum RoomStandingMode {
  overall(null, null),
  quiz('quizRank', 'quizPoints'),
  word('wordRank', 'wordPoints'),
  truths('truthsRank', 'truthsPoints'),
  story('storyRank', 'storyPoints');

  const RoomStandingMode(this.rankKey, this.pointsKey);
  final String? rankKey, pointsKey;

  static RoomStandingMode forActivity(Object? type) => switch (type) {
    'QUIZ_ROUND' || DemoActivity.quiz => quiz,
    'WORD_CHALLENGE' || DemoActivity.wordClue => word,
    'TWO_TRUTHS' || DemoActivity.twoTruths => truths,
    'FINISH_SENTENCE' || DemoActivity.storyChain => story,
    _ => overall,
  };
}

class RoomStanding {
  const RoomStanding(this.userId, this.rank, this.points);

  final String userId;
  final int rank, points;
}

class RoomStandings {
  const RoomStandings._(this._entries);

  factory RoomStandings.fromSnapshot(Object? gamification) {
    if (gamification is! Map) return const RoomStandings._({});
    final entries = <RoomStandingMode, List<RoomStanding>>{};
    for (final mode in RoomStandingMode.values) {
      final raw =
          gamification[mode == RoomStandingMode.overall
              ? 'leaderboard'
              : 'players'];
      if (raw is! List) continue;
      final seen = <String>{};
      final rows = <RoomStanding>[];
      for (final entry in raw.whereType<Map>()) {
        final id = entry['userId'];
        final rank = entry[mode.rankKey ?? 'rank'];
        final points = entry[mode.pointsKey ?? 'points'];
        if (id is! String ||
            id.isEmpty ||
            rank is! int ||
            rank < 1 ||
            points is! int ||
            points < 0 ||
            !seen.add(id)) {
          continue;
        }
        rows.add(RoomStanding(id, rank, points));
      }
      if (mode != RoomStandingMode.overall) {
        // Player stats are not ordered by game. Keep the server's ranks,
        // with a stable identity order within a tied rank.
        rows.sort((a, b) {
          final order = a.rank.compareTo(b.rank);
          return order == 0 ? a.userId.compareTo(b.userId) : order;
        });
      }
      entries[mode] = List.unmodifiable(rows);
    }
    return RoomStandings._(Map.unmodifiable(entries));
  }

  /// Local demo-only standings; production never derives points or ranks.
  factory RoomStandings.preview(
    String viewer,
    List<String> peers,
    Map<RoomStandingMode, int> scores,
  ) {
    final entries = <RoomStandingMode, List<RoomStanding>>{};
    final modeCount = (scores.length - 1).clamp(
      1,
      RoomStandingMode.values.length,
    );
    for (final mode in RoomStandingMode.values) {
      final points = scores[mode];
      if (points == null) continue;
      final sample = <String, int>{
        viewer: points,
        for (final (index, name)
            in peers.where((n) => n != viewer).take(4).indexed)
          name:
              (4 - index) *
              20 *
              (mode == RoomStandingMode.overall ? modeCount : 1),
      };
      final rows = sample.entries.toList()
        ..sort((a, b) {
          final order = b.value.compareTo(a.value);
          return order == 0 ? a.key.compareTo(b.key) : order;
        });
      var rank = 1;
      final ranked = <RoomStanding>[];
      for (final (index, row) in rows.indexed) {
        if (index > 0 && row.value != rows[index - 1].value) {
          rank = index + 1;
        }
        ranked.add(RoomStanding(row.key, rank, row.value));
      }
      entries[mode] = List.unmodifiable(ranked);
    }
    return RoomStandings._(Map.unmodifiable(entries));
  }

  final Map<RoomStandingMode, List<RoomStanding>> _entries;

  List<RoomStanding> forMode(RoomStandingMode mode) =>
      _entries[mode] ?? const [];

  bool get isEmpty => _entries.values.every((rows) => rows.isEmpty);
}
