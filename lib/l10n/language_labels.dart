import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_catalog.dart';
import 'package:sadafm_mobile/l10n/language_display_names.dart';

export 'package:sadafm_mobile/l10n/language_catalog.dart'
    show
        languageByCode,
        languageCatalog,
        languageCodes,
        languageFlagCountryCodeFor,
        languageSearchAliases,
        popularLanguageCodes;

String baseLanguageCode(String code) =>
    code.trim().split('-').first.toLowerCase();

/// Compact title-cased code for flag-paired pills (e.g. `fr` → `Fr`, `en` → `En`).
String shortLanguageCode(String code) {
  final base = baseLanguageCode(code);
  if (base.isEmpty) return code;
  return '${base[0].toUpperCase()}${base.substring(1)}';
}

LanguageOption? languageOption(String code) =>
    languageByCode[baseLanguageCode(code)];

String languageLabel(BuildContext c, String code) {
  final normalized = baseLanguageCode(code);
  final locale = Localizations.localeOf(c).languageCode;
  return languageDisplayNames[locale]?[normalized] ??
      switch (normalized) {
        'ar' => c.l.arabic,
        'fr' => c.l.french,
        'en' => c.l.english,
        _ => languageOption(code)?.name ?? code,
      };
}

String languageNativeLabel(String code) =>
    languageOption(code)?.nativeName ?? code;

String levelLabel(BuildContext c, String level) =>
    switch (level.toUpperCase()) {
      'BEGINNER' => c.l.beginner,
      'INTERMEDIATE' => c.l.intermediate,
      'ADVANCED' => c.l.advanced,
      'FLUENT' => c.l.fluent,
      _ => level,
    };
