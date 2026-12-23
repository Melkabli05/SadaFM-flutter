import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/live_notifications_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  for (final canRecheck in [true, false]) {
    testWidgets(
      'live alerts recover a failed write without inventing current state (recheck: $canRecheck)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var muted = false;
        var failed = false;
        var allowWrite = false;
        var writes = 0;
        final client = MockClient((request) async {
          expect(
            request.url.path,
            '/api/v1/users/hana/follow/live-notifications',
          );
          if (request.method == 'GET') {
            return !failed || canRecheck
                ? http.Response(jsonEncode({'muted': muted}), 200)
                : http.Response('', 503);
          }
          expect(request.method, 'PATCH');
          ++writes;
          final value = (jsonDecode(request.body) as Map)['muted'] as bool;
          if (!allowWrite) {
            failed = true;
            return http.Response('', 503);
          }
          muted = value;
          return http.Response('', 204);
        });
        addTearDown(client.close);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              userClientProvider.overrideWithValue(
                ApiClient(
                  origin: Uri.https('example.test'),
                  client: client,
                  accessToken: () async => 'fixture',
                ),
              ),
            ],
            child: MaterialApp(
              theme: SadaTheme.highContrastDark,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.8),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: const Scaffold(
                body: LiveNotificationsSheet(
                  memberId: 'hana',
                  memberName: 'Hana',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final switchTile = find.byType(SwitchListTile);
        expect(tester.widget<SwitchListTile>(switchTile).value, isTrue);
        await tester.tap(switchTile);
        await tester.pumpAndSettle();
        expect(writes, 1);
        expect(muted, isFalse);
        expect(find.byType(RequestFeedback), findsOneWidget);
        if (canRecheck) {
          expect(tester.widget<SwitchListTile>(switchTile).value, isTrue);
        } else {
          expect(switchTile, findsNothing);
        }
        failed = false;
        allowWrite = true;
        await tester.tap(find.widgetWithText(TextButton, 'Try again'));
        await tester.pumpAndSettle();
        expect(
          writes,
          1,
          reason: 'Retry reads the actual state, not a new write.',
        );
        expect(tester.widget<SwitchListTile>(switchTile).value, isTrue);
        await tester.tap(switchTile);
        await tester.pumpAndSettle();
        expect(writes, 2);
        expect(muted, isTrue);
        expect(tester.widget<SwitchListTile>(switchTile).value, isFalse);
        expect(find.byType(RequestFeedback), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
