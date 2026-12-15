typedef AvailabilityEntry = ({int dayOfWeek, String slot});

class ProfileDetails {
  const ProfileDetails({
    this.interests = const [],
    this.learningObjectives = const [],
    this.availability = const [],
    this.timezone,
  });

  factory ProfileDetails.fromJson(Map<String, dynamic> data) => ProfileDetails(
    interests: _stringList(data['interests']),
    learningObjectives: _stringList(data['learningObjectives']),
    availability: [
      for (final entry in data['availability'] as List? ?? const [])
        if (entry is Map<String, dynamic> &&
            entry['dayOfWeek'] is int &&
            entry['slot'] is String)
          (dayOfWeek: entry['dayOfWeek'] as int, slot: entry['slot'] as String),
    ],
    timezone: switch (data['timezone']) {
      String value when value.isNotEmpty => value,
      _ => null,
    },
  );

  final List<String> interests;
  final List<String> learningObjectives;
  final List<AvailabilityEntry> availability;
  final String? timezone;

  Map<String, dynamic> toJson() => {
    'interests': interests,
    'learningObjectives': learningObjectives,
    'availability': [
      for (final entry in availability)
        {'dayOfWeek': entry.dayOfWeek, 'slot': entry.slot},
    ],
    'timezone': timezone ?? '',
  };

  bool matches(ProfileDetails other) =>
      _sameValues(interests, other.interests) &&
      _sameValues(learningObjectives, other.learningObjectives) &&
      _sameValues(availability, other.availability) &&
      timezone == other.timezone;

  static List<String> _stringList(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];

  static bool _sameValues<T>(Iterable<T> left, Iterable<T> right) {
    final leftValues = left.toSet();
    final rightValues = right.toSet();
    return leftValues.length == rightValues.length &&
        leftValues.containsAll(rightValues);
  }
}

class MatchExplanation {
  const MatchExplanation(this.reasons, {this.score});

  factory MatchExplanation.fromJson(Object? value) {
    final data = value as Map<String, dynamic>;
    final score = data['score'];
    return MatchExplanation([
      for (final reason in data['reasons'] as List? ?? const [])
        if (reason is Map<String, dynamic>) MatchReason.fromJson(reason),
    ], score: score is int && score >= 0 && score <= 100 ? score : null);
  }

  final List<MatchReason> reasons;
  final int? score;
}

class MatchReason {
  const MatchReason(this.code, this.values);

  factory MatchReason.fromJson(Map<String, dynamic> data) => MatchReason(
    data['code'] as String,
    ProfileDetails._stringList(data['values']),
  );

  final String code;
  final List<String> values;
}
