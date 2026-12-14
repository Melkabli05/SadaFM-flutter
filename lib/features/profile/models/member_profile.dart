import 'package:sadafm_mobile/features/profile/models/profile_details.dart';

class MemberProfile {
  const MemberProfile(
    this.id,
    this.name,
    this.username,
    this.nativeLanguage,
    this.learning,
    this.bio,
    this.avatarUrl, {
    this.nativeLanguages = const [],
    this.details = const ProfileDetails(),
    this.matchExplanation,
  });
  factory MemberProfile.fromJson(Object? value) {
    final data = value as Map<String, dynamic>;
    final nativeLanguage = data['nativeLanguage'] as String;
    return MemberProfile(
      data['id'] as String,
      data['displayName'] as String,
      data['username'] as String,
      nativeLanguage,
      [
        for (final entry in data['learningLanguages'] as List)
          entry['languageCode'] as String,
      ],
      data['bio'] as String? ?? '',
      data['avatarUrl'] as String?,
      nativeLanguages:
          (data['nativeLanguages'] as List?)?.cast<String>() ??
          [nativeLanguage],
      details: ProfileDetails.fromJson(data),
      matchExplanation: data['matchExplanation'] is Map<String, dynamic>
          ? MatchExplanation.fromJson(data['matchExplanation'])
          : null,
    );
  }
  final String id, name, username, nativeLanguage, bio;
  final String? avatarUrl;
  final List<String> nativeLanguages;
  final List<String> learning;
  final ProfileDetails details;
  final MatchExplanation? matchExplanation;
}
