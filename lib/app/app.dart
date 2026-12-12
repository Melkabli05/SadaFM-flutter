import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';
import 'package:sadafm_mobile/app/router.dart';
import 'package:sadafm_mobile/app/live_router.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

class SadaApp extends ConsumerWidget {
  const SadaApp({super.key}) : preview = false;
  const SadaApp.preview({super.key}) : preview = true;
  final bool preview;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn =
        !preview && ref.watch(sessionProvider).asData?.value != null;
    final ready =
        signedIn && ref.watch(memberProfileProvider).asData?.value != null;
    final prefs = ready
        ? ref.watch(accountPreferencesProvider).asData?.value
        : null;
    return MaterialApp.router(
      title: 'SadaFM',
      restorationScopeId: 'sadafm_app',
      debugShowCheckedModeBanner: false,
      theme: SadaTheme.light,
      darkTheme: SadaTheme.dark,
      highContrastTheme: SadaTheme.highContrastLight,
      highContrastDarkTheme: SadaTheme.highContrastDark,
      themeMode: preview
          ? ref.watch(themeProvider)
          : prefs?.theme ?? ThemeMode.system,
      locale: preview ? ref.watch(localeProvider) : prefs?.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: preview
          ? ref.watch(routerProvider)
          : ref.watch(liveRouterProvider),
    );
  }
}
