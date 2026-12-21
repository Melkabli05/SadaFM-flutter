import 'package:sadafm_mobile/features/profile/models/profile_details.dart';

/// Local data for the offline profile; signed-in accounts use MemberProfile.
class ProfileData {
  const ProfileData(
    this.name,
    this.bio, {
    this.username = '',
    this.avatarUrl,
    this.countryCode,
    this.learning = const {'en': 'intermediate'},
    this.details = const ProfileDetails(),
    this.memberSince,
  });

  final String name, bio, username;
  final String? avatarUrl, countryCode;
  final Map<String, String> learning;
  final ProfileDetails details;
  final DateTime? memberSince;

  ProfileData withEdits(
    String name,
    String bio, {
    Map<String, String>? learning,
    ProfileDetails? details,
  }) => ProfileData(
    name,
    bio,
    username: username,
    avatarUrl: avatarUrl,
    countryCode: countryCode,
    learning: learning == null ? this.learning : Map.unmodifiable(learning),
    details: details ?? this.details,
    memberSince: memberSince,
  );
}
