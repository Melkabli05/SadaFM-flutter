class ProfileData {
  const ProfileData(
    this.name,
    this.bio, {
    this.learning = const {'en': 'intermediate'},
  });
  final String name, bio;
  final Map<String, String> learning;
}
