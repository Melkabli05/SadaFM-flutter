import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('a failed public language read can be retried', (tester) async {
    var requests = 0;
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/users/member/languages');
      requests++;
      if (requests == 1) return http.Response('{"type":"urn:test"}', 503);
      return http.Response(
        '{"userId":"member","nativeLanguages":["en"],"learningLanguages":[{"languageCode":"fr","proficiencyLevel":"INTERMEDIATE"}]}',
        200,
      );
    });
    addTearDown(client.close);
    final api = ApiClient(
      origin: Uri.https('users.test'),
      client: client,
      accessToken: () async => 'token',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [userClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: LanguageMatrixSection(userId: 'member')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Couldn’t complete that request. Try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(requests, 2);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('French'), findsOneWidget);
    expect(find.text('Learning · Intermediate'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CircleAvatar &&
            widget.backgroundColor ==
                SadaTheme.light.colorScheme.primaryContainer,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CircleAvatar &&
            widget.backgroundColor ==
                SadaTheme.light.colorScheme.tertiaryContainer,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
