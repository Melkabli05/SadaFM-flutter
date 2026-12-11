class MemberProfile {
  const MemberProfile(
    this.id,
    this.name,
    this.username,
    this.nativeLanguage,
    this.learning,
    this.bio,
    this.avatarUrl,
  );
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
    );
  }
  final String id, name, username, nativeLanguage, bio;
  final String? avatarUrl;
  final List<String> learning;
}
