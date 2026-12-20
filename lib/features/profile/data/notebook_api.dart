import 'dart:math';

import 'package:sadafm_mobile/core/network/api_client.dart';

class NotebookEntry {
  const NotebookEntry({
    required this.id,
    required this.word,
    required this.clue,
    required this.savedAt,
    this.categoryLabel,
    this.personalNote,
    this.languageCode,
    this.reviewedAt,
  });

  factory NotebookEntry.fromJson(Map<String, dynamic> json) => NotebookEntry(
    id: json['id'] as String,
    word: json['word'] as String,
    clue: json['clue'] as String,
    savedAt: json['savedAt'] as int,
    categoryLabel: json['categoryLabel'] as String?,
    personalNote: json['personalNote'] as String?,
    languageCode: json['languageCode'] as String?,
    reviewedAt: json['reviewedAt'] as int?,
  );

  final String id, word, clue;
  final String? categoryLabel, personalNote, languageCode;
  final int savedAt;
  final int? reviewedAt;

  Map<String, Object?> toJson() => {
    'word': word,
    'clue': clue,
    'savedAt': savedAt,
    'categoryLabel': ?categoryLabel,
    'personalNote': ?personalNote,
    'languageCode': ?languageCode,
    'reviewedAt': ?reviewedAt,
  };
}

class NotebookApi {
  const NotebookApi(this._http);

  final ApiClient _http;
  static const _path = ['users', 'me', 'notebook'];

  Future<List<NotebookEntry>> list() async {
    final response = await _http.request('GET', _path);
    return (response.data as List).map(_parse).toList(growable: false);
  }

  Future<NotebookEntry> upsert(NotebookEntry entry) async {
    final response = await _http.request('PUT', [
      ..._path,
      entry.id,
    ], body: entry.toJson());
    return _parse(response.data);
  }

  Future<NotebookEntry> review(String id) async {
    final response = await _http.request('POST', [..._path, id, 'review']);
    return _parse(response.data);
  }

  Future<void> remove(String id) async {
    await _http.request('DELETE', [..._path, id]);
  }

  /// Do not replace notes, sources, or review history for an existing word.
  Future<NotebookEntry> saveWordClue(
    String word,
    String clue,
    String? languageCode,
  ) async {
    final cleanWord = word.trim();
    final existing = (await list())
        .where(
          (entry) => entry.word.trim().toLowerCase() == cleanWord.toLowerCase(),
        )
        .firstOrNull;
    if (existing != null) return existing;

    final now = DateTime.now().millisecondsSinceEpoch;
    final random = Random.secure();
    final id =
        'word-${now.toRadixString(36)}-${random.nextInt(1 << 30).toRadixString(36)}';
    return upsert(
      NotebookEntry(
        id: id,
        word: cleanWord,
        clue: clue.trim(),
        languageCode: languageCode,
        categoryLabel: 'Word Clue',
        savedAt: now,
      ),
    );
  }

  static NotebookEntry _parse(Object? data) =>
      NotebookEntry.fromJson(data as Map<String, dynamic>);
}
