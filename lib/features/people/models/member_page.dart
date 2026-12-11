class MemberSummary {
  MemberSummary.fromJson(Map<String, dynamic> data)
    : id = data['id'] as String,
      name = data['displayName'] as String,
      username = data['username'] as String,
      avatarUrl = data['avatarUrl'] as String?,
      language = data['nativeLanguage'] as String,
      following = data['followedByMe'] as bool;
  final String id, name, username, language;
  final String? avatarUrl;
  final bool following;
}

typedef MemberQuery = ({
  String term,
  String list,
  String? afterTime,
  String? afterId,
  int page,
});

class MemberPage {
  const MemberPage(this.members, this.next);
  final List<MemberSummary> members;
  final MemberQuery? next;
}
