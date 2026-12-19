/// Ranks and points are supplied by the live service, never calculated locally.
enum RoomStandingMode {
  overall(null, null),
  quiz('quizRank', 'quizPoints'),
  word('wordRank', 'wordPoints'),
  truths('truthsRank', 'truthsPoints'),
  story('storyRank', 'storyPoints');

  const RoomStandingMode(this.rankKey, this.pointsKey);
  final String? rankKey, pointsKey;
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

  final Map<RoomStandingMode, List<RoomStanding>> _entries;

  List<RoomStanding> forMode(RoomStandingMode mode) =>
      _entries[mode] ?? const [];

  bool get isEmpty => _entries.values.every((rows) => rows.isEmpty);
}
