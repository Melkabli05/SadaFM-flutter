/// The server owns story content, completion and individual consent. Never
/// infer permission from membership, author names or a missing consent entry.
enum StoryConsent {
  named('INCLUDE_NAME'),
  anonymous('ANONYMOUS'),
  private('EXCLUDE');

  const StoryConsent(this.code);
  final String code;
  static StoryConsent? fromWire(Object? value) =>
      values.where((consent) => consent.code == value).firstOrNull;
}

class ActivityStory {
  ActivityStory(this.activity);
  final Map<String, dynamic> activity;

  bool get completed => activity['status'] == 'COMPLETED';
  String? get authorId =>
      activity['authorId'] is String ? activity['authorId'] as String : null;
  String? get prompt =>
      activity['prompt'] is String ? activity['prompt'] as String : null;
  List<Map> get lines =>
      (activity['storyLines'] is List
              ? activity['storyLines'] as List
              : const [])
          .whereType<Map>()
          .toList(growable: false);
  Map? get summary =>
      activity['storySummary'] is Map ? activity['storySummary'] as Map : null;
  int get lineCount {
    final count = summary?['lineCount'];
    return count is int && count >= 0 ? count : lines.length;
  }

  StoryConsent? consentOf(String userId) {
    final consents = activity['storyConsents'];
    return consents is Map ? StoryConsent.fromWire(consents[userId]) : null;
  }

  bool isContributor(String userId) =>
      authorId == userId ||
      lines.any((line) => line['userId'] == userId) ||
      (summary?['contributors'] is List &&
          (summary!['contributors'] as List).whereType<Map>().any(
            (entry) => entry['userId'] == userId,
          ));

  /// Shared copies are based only on confirmed completed-story consent.
  /// Unknown user identity/consent is excluded, not guessed from a name.
  String sharedText() {
    if (!completed) return '';
    final copy = <String>[];
    final starter = authorId;
    final opening = prompt?.trim();
    if (starter != null &&
        opening != null &&
        opening.isNotEmpty &&
        (consentOf(starter) == StoryConsent.named ||
            consentOf(starter) == StoryConsent.anonymous)) {
      copy.add(opening);
    }
    for (final line in lines) {
      final id = line['userId'], raw = line['text'], name = line['author'];
      if (id is! String || raw is! String || raw.trim().isEmpty) continue;
      switch (consentOf(id)) {
        case StoryConsent.named:
          copy.add(
            name is String && name.trim().isNotEmpty
                ? '${name.trim()}: ${raw.trim()}'
                : raw.trim(),
          );
        case StoryConsent.anonymous:
          copy.add(raw.trim());
        case StoryConsent.private:
        case null:
          break;
      }
    }
    return copy.join('\n');
  }
}
