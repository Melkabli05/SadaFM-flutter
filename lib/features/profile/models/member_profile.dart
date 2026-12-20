import 'package:sadafm_mobile/features/profile/models/daily_discovery.dart';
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
    this.countryCode,
    this.details = const ProfileDetails(),
    this.matchExplanation,
    this.createdAt,
    this.socialStats,
    this.dailyDiscovery,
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
      countryCode: data['countryCode'] is String
          ? (data['countryCode'] as String).trim().toUpperCase()
          : null,
      details: ProfileDetails.fromJson(data),
      matchExplanation: data['matchExplanation'] is Map<String, dynamic>
          ? MatchExplanation.fromJson(data['matchExplanation'])
          : null,
      createdAt: switch (data['createdAt']) {
        String value => DateTime.tryParse(value),
        _ => null,
      },
      socialStats: _memberSocialStats(data['socialStats']),
      dailyDiscovery: DailyDiscovery.tryParse(data['dailyDiscovery']),
    );
  }
  final String id, name, username, nativeLanguage, bio;
  final String? avatarUrl;
  final String? countryCode;
  final List<String> nativeLanguages;
  final List<String> learning;
  final ProfileDetails details;
  final MatchExplanation? matchExplanation;
  final DateTime? createdAt;
  final MemberSocialStats? socialStats;
  final DailyDiscovery? dailyDiscovery;

  MemberProfile withPreservedSummaryFrom(MemberProfile? previous) {
    if (previous == null || (createdAt != null && socialStats != null)) {
      return this;
    }
    return MemberProfile(
      id,
      name,
      username,
      nativeLanguage,
      learning,
      bio,
      avatarUrl,
      nativeLanguages: nativeLanguages,
      countryCode: countryCode,
      details: details,
      matchExplanation: matchExplanation,
      createdAt: createdAt ?? previous.createdAt,
      socialStats: socialStats ?? previous.socialStats,
      dailyDiscovery: dailyDiscovery ?? previous.dailyDiscovery,
    );
  }
}

MemberSocialStats? _memberSocialStats(Object? value) {
  if (value is! Map<String, dynamic> ||
      value['followerCount'] is! int ||
      value['followingCount'] is! int) {
    return null;
  }
  return MemberSocialStats.fromJson(value);
}

class MemberSocialStats {
  const MemberSocialStats({
    required this.followerCount,
    required this.followingCount,
  });

  factory MemberSocialStats.fromJson(Map<String, dynamic> data) =>
      MemberSocialStats(
        followerCount: data['followerCount'] as int,
        followingCount: data['followingCount'] as int,
      );

  final int followerCount;
  final int followingCount;
}
