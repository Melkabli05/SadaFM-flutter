import 'package:flag/flag.dart' as flag_package;
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/l10n/language_catalog.dart';

void main() {
  test('language flags follow the Angular catalog mappings', () {
    expect(languageFlagCountryCodeFor('en'), 'GB');
    expect(languageFlagCountryCodeFor('es'), 'ES');
    expect(languageFlagCountryCodeFor('fr'), 'FR');
    expect(languageFlagCountryCodeFor('ar'), 'SA');
    expect(languageFlagCountryCodeFor('pt'), 'BR');
    expect(languageFlagCountryCodeFor('en-US'), 'GB');
    expect(languageFlagCountryCodeFor('unknown'), isNull);
  });

  test('every supported language uses a flag supported by the package', () {
    expect(languageFlagCountryCodes.keys.toSet(), languageCodes.toSet());
    expect(
      languageCatalog.every((language) {
        final countryCode = languageFlagCountryCodeFor(language.code);
        return countryCode != null &&
            flag_package.Flag.flagsCode.contains(countryCode.toLowerCase());
      }),
      isTrue,
    );
  });
}
