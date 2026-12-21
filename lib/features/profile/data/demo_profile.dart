import 'package:sadafm_mobile/features/profile/models/profile_data.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';

/// Fictional account data for the offline Profile tab, not a member API seed.
final demoProfile = ProfileData(
  'Jilali',
  'I like small rooms where everyone gets a turn. Ask me about a film you loved '
      'or a dish you grew up with.',
  username: 'jilali',
  avatarUrl: 'asset:assets/avatars/jilali.jpg',
  countryCode: 'MA',
  learning: const {'en': 'intermediate', 'fr': 'beginner'},
  details: const ProfileDetails(
    interests: ['COOKING', 'FILM_TV', 'BOOKS', 'TRAVEL'],
    learningObjectives: ['CONFIDENCE_SPEAKING', 'CULTURE_MEDIA'],
    availability: [
      (dayOfWeek: DateTime.tuesday, slot: 'EVENING'),
      (dayOfWeek: DateTime.thursday, slot: 'EVENING'),
      (dayOfWeek: DateTime.saturday, slot: 'MORNING'),
    ],
    timezone: 'Africa/Casablanca',
  ),
  memberSince: DateTime.utc(2025, 9),
);
