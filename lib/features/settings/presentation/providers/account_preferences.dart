import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/data/preferences_api.dart';

class AccountPreferences {
  AccountPreferences.fromJson(Map<String, dynamic> data, this.etag)
    : theme = ThemeMode.values.byName((data['theme'] as String).toLowerCase()),
      locale = Locale(data['uiLanguage'] as String);
  final ThemeMode theme;
  final Locale locale;
  final String? etag;
}

final accountPreferencesProvider =
    AsyncNotifierProvider.autoDispose<
      AccountPreferenceController,
      AccountPreferences
    >(AccountPreferenceController.new, retry: (_, _) => null);

class AccountPreferenceController extends AsyncNotifier<AccountPreferences> {
  late PreferencesApi api;
  bool _saving = false;
  @override
  Future<AccountPreferences> build() async {
    api = PreferencesApi(ref.watch(userClientProvider));
    final result = await api.preferences();
    return AccountPreferences.fromJson(
      result.data as Map<String, dynamic>,
      result.etag,
    );
  }

  Future<void> savePreferences({ThemeMode? theme, String? language}) async {
    if (_saving) return;
    _saving = true;
    try {
      final result = await api.update({
        if (theme != null) 'theme': theme.name.toUpperCase(),
        'uiLanguage': ?language,
      });
      if (ref.mounted) {
        state = AsyncData(
          AccountPreferences.fromJson(
            result.data as Map<String, dynamic>,
            result.etag,
          ),
        );
      }
    } catch (_) {
      if (ref.mounted) ref.invalidateSelf();
      rethrow;
    } finally {
      _saving = false;
    }
  }
}
