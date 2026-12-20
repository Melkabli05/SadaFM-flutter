import 'dart:convert';

import 'package:flutter/services.dart';

enum GamePackDifficulty { easy, medium, hard }

class ReadyGameItem {
  ReadyGameItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      difficulty = GamePackDifficulty.values.byName(
        json['difficulty'] as String,
      ),
      fields = List<String>.unmodifiable(json['fields'] as List),
      label = json['label'] as String?,
      oddIndex = json['oddIndex'] as int?,
      explanation = json['explanation'] as String?,
      followUps = List<String>.unmodifiable(
        json['followUps'] as List? ?? const [],
      ),
      vocabHint = json['vocabHint'] as String?;

  final String id;
  final GamePackDifficulty difficulty;
  final List<String> fields;
  final String? label, explanation, vocabHint;
  final int? oddIndex;
  final List<String> followUps;
}

/// The three localized assets mirror the 60 non-quiz packs in the web
/// frontend's room/data-access/game-packs catalog. Unlike quizzes, these
/// populate the existing editable fields: the server does not resolve pack IDs.
class ReadyGamePack {
  ReadyGamePack.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      title = json['title'] as String,
      description = json['description'] as String,
      category = json['category'] as String,
      categoryId = json['categoryId'] as String,
      items = List<ReadyGameItem>.unmodifiable(
        (json['items'] as List).map(
          (item) => ReadyGameItem.fromJson(item as Map<String, dynamic>),
        ),
      );

  final String id, title, description, category, categoryId;
  final List<ReadyGameItem> items;

  static const supportedLanguages = {'en', 'fr', 'ar'};

  static String languageCode(String language) =>
      language.trim().toLowerCase().split(RegExp('[-_]')).first;

  static Future<List<ReadyGamePack>> load(
    AssetBundle bundle, {
    required String mode,
    required String language,
  }) async {
    final code = languageCode(language);
    if (!supportedLanguages.contains(code)) return const [];
    final data = jsonDecode(
      await bundle.loadString('assets/activities/ready_game_packs_$code.json'),
    ) as List;
    return [
      for (final pack in data.cast<Map<String, dynamic>>())
        if (pack['mode'] == mode && pack['language'] == code)
          ReadyGamePack.fromJson(pack),
    ];
  }
}

typedef GamePackSelection = ({ReadyGamePack pack, List<ReadyGameItem> items});
