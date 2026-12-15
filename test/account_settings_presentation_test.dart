import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'Settings sections keep theme, switch and blocked-person callbacks',
    (tester) async {
      final updates = <Object?>[];
      var openBlocked = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AccountPreferencesForm(
                preferences: AccountPreferences.fromJson({
                  'theme': 'LIGHT',
                  'uiLanguage': 'en',
                }, null),
                isSaving: false,
                onUpdate:
                    ({
                      theme,
                      language,
                      showOnlineStatus,
                      invitePolicy,
                      notification,
                      enabled,
                    }) async {
                      updates.add(theme ?? notification);
                      if (enabled != null) updates.add(enabled);
                    },
                onOpenBlocked: () => openBlocked = true,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SettingsSection), findsNWidgets(3));
      expect(find.text('Dark'), findsNothing);

      Future<void> open(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await open(find.text('Appearance'));
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      await open(find.text('Dark'));
      await open(find.text('Appearance'));
      await open(find.text('Notifications'));
      expect(find.byType(SwitchListTile), findsNWidgets(4));
      await open(find.byType(SwitchListTile).first);
      await open(find.text('Notifications'));
      await open(find.text('Privacy & safety'));
      await open(find.text('Blocked people'));
      expect(updates, [ThemeMode.dark, 'hostWentLive', false]);
      expect(openBlocked, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
