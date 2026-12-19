import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  test('unsupported messaging preference stays unavailable', () {
    final prefs = AccountPreferences.fromJson({
      'theme': 'LIGHT',
      'uiLanguage': 'en',
      'privacy': {'messagingContactPolicy': 'FUTURE_UNKNOWN'},
    }, null);
    expect(prefs.messagingPreference, isNull);
  });

  testWidgets('shows the limitation and saves just the web preference', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final writes = <Object?>[];
    var current = 'ALLOW_REQUESTS';
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/users/me/preferences');
      if (request.method == 'PATCH') {
        expect(
          request.headers['content-type'],
          startsWith('application/merge-patch+json'),
        );
        final data = jsonDecode(request.body) as Map;
        writes.add(data);
        current = (data['privacy'] as Map)['messagingContactPolicy'] as String;
      }
      return http.Response(
        jsonEncode({
          'theme': 'DARK',
          'uiLanguage': 'ar',
          'privacy': {'messagingContactPolicy': current},
        }),
        200,
      );
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userClientProvider.overrideWithValue(
            ApiClient(
              origin: Uri.https('user.test'),
              client: client,
              accessToken: () async => 'fixture',
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Consumer(
                builder: (context, ref, _) {
                  final state = ref.watch(accountPreferencesProvider);
                  final preferences = state.asData?.value;
                  return preferences == null
                      ? const SizedBox.shrink()
                      : AccountPreferencesForm(
                          preferences: preferences,
                          isSaving: state.isLoading,
                          onUpdate: ref
                              .read(accountPreferencesProvider.notifier)
                              .savePreferences,
                          onOpenBlocked: () {},
                        );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tapVisible(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tapVisible(find.text('الخصوصية والأمان'));
    final future = find.text('تفضيل المراسلة مستقبلاً');
    expect(
      find.textContaining('لا يغيّر هذا من يمكنه مراسلتك الآن.'),
      findsOneWidget,
    );
    await tapVisible(future);
    final mutual = find.widgetWithText(
      RadioListTile<MessagingPreference>,
      'المتابعون المتبادلون',
    );
    await tapVisible(mutual);
    expect(writes, [
      {
        'privacy': {'messagingContactPolicy': 'MUTUALS'},
      },
    ]);
    expect(
      find.textContaining('الاختيار المحفوظ: المتابعون المتبادلون.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
