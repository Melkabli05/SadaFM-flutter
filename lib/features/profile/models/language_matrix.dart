class LearningLanguageEntry {
  const LearningLanguageEntry(this.languageCode, this.proficiencyLevel);

  factory LearningLanguageEntry.fromJson(Map<String, dynamic> data) =>
      LearningLanguageEntry(
        data['languageCode'] as String,
        data['proficiencyLevel'] as String? ?? 'BEGINNER',
      );

  final String languageCode;
  final String proficiencyLevel;
}

class LanguageMatrix {
  const LanguageMatrix({
    required this.nativeLanguages,
    required this.learningLanguages,
  });

  factory LanguageMatrix.fromJson(Map<String, dynamic> data) => LanguageMatrix(
    nativeLanguages: (data['nativeLanguages'] as List).cast<String>(),
    learningLanguages: (data['learningLanguages'] as List)
        .cast<Map<String, dynamic>>()
        .map(LearningLanguageEntry.fromJson)
        .toList(),
  );

  final List<String> nativeLanguages;
  final List<LearningLanguageEntry> learningLanguages;
}
