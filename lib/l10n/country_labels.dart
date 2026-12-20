import 'package:flutter/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_country_catalog.dart';

String? countryLabel(BuildContext context, String? code) {
  final normalized = code?.trim().toUpperCase();
  if (normalized == null || normalized.length != 2) return null;
  final entry = profileCountries
      .where((entry) => entry.$1 == normalized)
      .firstOrNull;
  return entry == null
      ? null
      : profileCountryName(entry, Localizations.localeOf(context).languageCode);
}
