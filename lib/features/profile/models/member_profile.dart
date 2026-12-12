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
    this.details = const ProfileDetails(),
    this.matchExplanation,
  });
  factory MemberProfile.fromJson(Object? value) {
    final data = value as Map<String, dynamic>;
    return MemberProfile(
      data['id'] as String,
      data['displayName'] as String,
      data['username'] as String,
      data['nativeLanguage'] as String,
      [
        for (final entry in data['learningLanguages'] as List)
          entry['languageCode'] as String,
      ],
      data['bio'] as String? ?? '',
      data['avatarUrl'] as String?,
      details: ProfileDetails.fromJson(data),
      matchExplanation: data['matchExplanation'] is Map<String, dynamic>
          ? MatchExplanation.fromJson(data['matchExplanation'])
          : null,
    );
  }
  final String id, name, username, nativeLanguage, bio;
  final String? avatarUrl;
  final List<String> learning;
  final ProfileDetails details;
  final MatchExplanation? matchExplanation;
}
