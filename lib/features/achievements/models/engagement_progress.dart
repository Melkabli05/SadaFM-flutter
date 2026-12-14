class EngagementProgress {
  const EngagementProgress({
    required this.totalPoints,
    required this.wordSolvesCount,
    required this.quizCorrectCount,
    required this.activitiesParticipatedCount,
    required this.activeDaysCount,
    required this.summary,
    required this.badges,
  });

  factory EngagementProgress.fromJson(Object? value) {
    final data = value as Map<String, dynamic>;
    final summaryData = data['summary'] as Map<String, dynamic>;
    return EngagementProgress(
      totalPoints: data['totalPoints'] as int,
      wordSolvesCount: data['wordSolvesCount'] as int,
      quizCorrectCount: data['quizCorrectCount'] as int,
      activitiesParticipatedCount: data['activitiesParticipatedCount'] as int,
      activeDaysCount: data['activeDaysCount'] as int,
      summary: EngagementProgressSummary.fromJson(summaryData),
      badges: [
        for (final badge in data['badges'] as List)
          AchievementBadge.fromJson(badge as Map<String, dynamic>),
      ],
    );
  }

  final int totalPoints;
  final int wordSolvesCount;
  final int quizCorrectCount;
  final int activitiesParticipatedCount;
  final int activeDaysCount;
  final EngagementProgressSummary summary;
  final List<AchievementBadge> badges;
}

class EngagementProgressSummary {
  const EngagementProgressSummary({
    required this.unlockedCount,
    required this.totalCount,
  });

  factory EngagementProgressSummary.fromJson(Map<String, dynamic> data) =>
      EngagementProgressSummary(
        unlockedCount: data['unlockedCount'] as int,
        totalCount: data['totalCount'] as int,
      );

  final int unlockedCount;
  final int totalCount;
}

class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.unlocked,
    required this.current,
    required this.target,
    required this.progressPercent,
    required this.progressLabel,
    required this.categoryLabel,
  });

  factory AchievementBadge.fromJson(Map<String, dynamic> data) =>
      AchievementBadge(
        id: data['id'] as String,
        title: data['title'] as String,
        description: data['description'] as String,
        category: data['category'] as String,
        icon: data['icon'] as String,
        unlocked: data['unlocked'] as bool,
        current: data['current'] as int,
        target: data['target'] as int,
        progressPercent: data['progressPercent'] as int,
        progressLabel: data['progressLabel'] as String,
        categoryLabel: data['categoryLabel'] as String,
      );

  final String id;
  final String title;
  final String description;
  final String category;
  final String icon;
  final bool unlocked;
  final int current;
  final int target;
  final int progressPercent;
  final String progressLabel;
  final String categoryLabel;
}
