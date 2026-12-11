import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final themeProvider = NotifierProvider<ThemePreference, ThemeMode>(
  ThemePreference.new,
);

class ThemePreference extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;
  void select(ThemeMode mode) => state = mode;
}

final localeProvider = NotifierProvider<LocalePreference, Locale?>(
  LocalePreference.new,
);

class LocalePreference extends Notifier<Locale?> {
  @override
  Locale? build() => null;
  void select(Locale? locale) => state = locale;
}
