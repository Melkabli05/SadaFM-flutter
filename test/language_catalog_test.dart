import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/l10n/language_catalog.dart';

void main() {
  test('language flags follow the Angular catalog mappings', () {
    expect(languageFlagForCode('en'), '🇬🇧');
    expect(languageFlagForCode('es'), '🇪🇸');
    expect(languageFlagForCode('fr'), '🇫🇷');
    expect(languageFlagForCode('ar'), '🇸🇦');
    expect(languageFlagForCode('pt'), '🇧🇷');
    expect(languageFlagForCode('en-US'), '🇬🇧');
    expect(languageFlagForCode('unknown'), '🌐');
  });

  test('every supported language has a flag mapping', () {
    expect(languageFlagCountryCodes.keys.toSet(), languageCodes.toSet());
    expect(
      languageCatalog.every(
        (language) => languageFlagForCode(language.code) != '🌐',
      ),
      isTrue,
    );
  });
}
