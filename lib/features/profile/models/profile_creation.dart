import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';

/// The existing CreateProfileRequest. Availability and username are not part
/// of the mobile first-use form.
class ProfileCreation {
  const ProfileCreation({
    required this.name,
    required this.nativeLanguage,
    required this.gender,
    this.countryCode,
    this.bio,
    this.learning = const [],
    this.interests = const [],
    this.objectives = const [],
  });

  static const maxNameLength = 50;
  static const maxBioLength = 300;
  static const maxLearning = 2;
  static const maxInterests = 8;
  static const maxObjectives = 4;

  final String name;
  final String nativeLanguage;
  final String gender;
  final String? countryCode;
  final String? bio;
  final List<LearningLanguageEntry> learning;
  final List<String> interests;
  final List<String> objectives;

  Map<String, Object> toJson() => {
    'displayName': name.trim(),
    'nativeLanguage': nativeLanguage,
    'gender': gender,
    if (countryCode case final code?) 'countryCode': code,
    if (bio?.trim() case final value? when value.isNotEmpty) 'bio': value,
    if (learning.isNotEmpty)
      'learningLanguages': [
        for (final language in learning)
          {
            'languageCode': language.languageCode,
            'proficiencyLevel': language.proficiencyLevel,
          },
      ],
    if (interests.isNotEmpty) 'interests': interests,
    if (objectives.isNotEmpty) 'learningObjectives': objectives,
  };
}
