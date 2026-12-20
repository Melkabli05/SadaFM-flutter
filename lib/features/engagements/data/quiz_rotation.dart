import 'dart:async';

import 'package:flutter/services.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_quiz_pack.dart';

/// Device-local question history, independent for each account and pack.
/// Preview never modifies history; only a confirmed start commits it.
class QuizRotation {
  const QuizRotation({this.used = const {}, this.last = const {}});
  final Set<String> used, last;

  static const _channel = MethodChannel('sadafm/quiz_rotation');
  static const _timeout = Duration(seconds: 2);

  static String key(String account, String pack) =>
      '${Uri.encodeComponent(account)}:${Uri.encodeComponent(pack)}';

  static Future<QuizRotation> read(String key, ReadyQuizPack pack) async {
    try {
      final result = await _channel
          .invokeMapMethod<String, dynamic>('read', key)
          .timeout(_timeout);
      final valid = pack.availableIds(QuizPackDifficulty.all).toSet();
      Set<String> ids(String name) {
        final raw = result?[name];
        return raw is List
            ? raw.whereType<String>().where(valid.contains).toSet()
            : {};
      }

      return QuizRotation(used: ids('used'), last: ids('last'));
    } on PlatformException {
      return const QuizRotation();
    } on MissingPluginException {
      return const QuizRotation();
    } on TimeoutException {
      return const QuizRotation();
    }
  }

  List<String> preview(
    ReadyQuizPack pack,
    int count,
    QuizPackDifficulty difficulty, {
    List<String> excluded = const [],
  }) {
    // Keep the initial preview predictable; new runs use the saved rotation.
    if (used.isEmpty) {
      return pack.preview(
        count: count,
        difficulty: difficulty,
        previous: excluded,
      );
    }
    final pool = pack.availableIds(difficulty);
    final omit = excluded.toSet();
    final unseen =
        pool.where((id) => !used.contains(id) && !omit.contains(id)).toList()
          ..shuffle();
    if (unseen.length >= count) return unseen.take(count).toList();
    // Begin a new cycle for this difficulty. Avoid the prior run and the
    // current preview wherever the available question count permits it.
    final alternatives =
        pool.where((id) => !last.contains(id) && !omit.contains(id)).toList()
          ..shuffle();
    final previous =
        pool.where((id) => last.contains(id) && !omit.contains(id)).toList()
          ..shuffle();
    final remainder = pool.where(omit.contains).toList()..shuffle();
    return [...alternatives, ...previous, ...remainder].take(count).toList();
  }

  QuizRotation confirmed(
    ReadyQuizPack pack,
    QuizPackDifficulty difficulty,
    List<String> ids,
  ) {
    final pool = pack.availableIds(difficulty).toSet();
    final base = ids.any(used.contains) ? used.difference(pool) : used;
    return QuizRotation(used: {...base, ...ids}, last: ids.toSet());
  }

  Future<void> save(String key) async {
    try {
      await _channel
          .invokeMethod<void>('write', {
            'key': key,
            'used': used.toList(),
            'last': last.toList(),
          })
          .timeout(_timeout);
    } on PlatformException {
      // Storage failure cannot undo the confirmed server game.
    } on MissingPluginException {
      // Non-native fixtures can still start a game.
    } on TimeoutException {
      // Never keep an already confirmed game waiting for local storage.
    }
  }
}
