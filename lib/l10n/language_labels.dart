import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

const languageCodes = [
  'en',
  'es',
  'fr',
  'ar',
  'ja',
  'ko',
  'de',
  'pt',
  'it',
  'zh',
  'tr',
  'ru',
  'hi',
  'nl',
  'id',
  'pl',
];

const languageNativeNames = <String, String>{
  'es': 'español',
  'ja': '日本語',
  'ko': '한국어',
  'de': 'Deutsch',
  'pt': 'português',
  'it': 'italiano',
  'zh': '中文',
  'tr': 'Türkçe',
  'ru': 'русский',
  'hi': 'हिन्दी',
  'nl': 'Nederlands',
  'id': 'Bahasa Indonesia',
  'pl': 'polski',
};

String languageLabel(BuildContext c, String code) => switch (code) {
  'ar' => c.l.arabic,
  'fr' => c.l.french,
  'en' => c.l.english,
  _ => languageNativeNames[code] ?? code,
};

String levelLabel(BuildContext c, String level) =>
    switch (level.toUpperCase()) {
      'BEGINNER' => c.l.beginner,
      'INTERMEDIATE' => c.l.intermediate,
      'ADVANCED' => c.l.advanced,
      'FLUENT' => c.l.fluent,
      _ => level,
    };
