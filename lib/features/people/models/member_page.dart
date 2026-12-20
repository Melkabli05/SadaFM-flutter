import 'package:sadafm_mobile/features/profile/models/profile_details.dart';

class MemberSummary {
  MemberSummary.fromJson(Map<String, dynamic> data)
    : id = data['id'] as String,
      name = data['displayName'] as String,
      username = data['username'] as String,
      avatarUrl = data['avatarUrl'] as String?,
      language = data['nativeLanguage'] as String,
      nativeLanguages =
          (data['nativeLanguages'] as List?)?.cast<String>() ??
          [data['nativeLanguage'] as String],
      learningLanguages = [
        for (final entry in data['learningLanguages'] as List? ?? const [])
          if (entry is Map<String, dynamic> && entry['languageCode'] is String)
            entry['languageCode'] as String,
      ],
      following = data['followedByMe'] as bool,
      followsMe = data['followsMe'] == true,
      countryCode = data['countryCode'] as String?,
      matchExplanation = data['matchExplanation'] is Map<String, dynamic>
          ? MatchExplanation.fromJson(data['matchExplanation'])
          : null,
      liveRoomId = null;

  const MemberSummary._({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.language,
    required this.nativeLanguages,
    required this.learningLanguages,
    required this.following,
    required this.followsMe,
    required this.countryCode,
    required this.matchExplanation,
    required this.liveRoomId,
  });

  MemberSummary withLiveRoom(String? roomId) => MemberSummary._(
    id: id,
    name: name,
    username: username,
    avatarUrl: avatarUrl,
    language: language,
    nativeLanguages: nativeLanguages,
    learningLanguages: learningLanguages,
    following: following,
    followsMe: followsMe,
    countryCode: countryCode,
    matchExplanation: matchExplanation,
    liveRoomId: roomId,
  );

  final String id, name, username, language;
  final String? avatarUrl, countryCode;
  final List<String> nativeLanguages;
  final List<String> learningLanguages;
  final bool following, followsMe;
  final MatchExplanation? matchExplanation;
  final String? liveRoomId;
}

typedef MemberQuery = ({
  String term,
  String list,
  String? spokenLanguage,
  String? learningLanguage,
  String? afterTime,
  String? afterId,
  int page,
});

class MemberPage {
  const MemberPage(this.members, this.next);
  final List<MemberSummary> members;
  final MemberQuery? next;
}
