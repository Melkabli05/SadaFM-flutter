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
    expect(find.text('Intermediate'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('They are learning'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Card &&
            widget.color == SadaTheme.light.colorScheme.primaryContainer,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Card &&
            widget.color == SadaTheme.light.colorScheme.tertiaryContainer,
      ),
      findsOneWidget,
    );
    final top = find.byWidgetPredicate(
      (widget) => widget is Card && widget.shape == SadaShapes.connectedTop,
    );
    final bottom = find.byWidgetPredicate(
      (widget) => widget is Card && widget.shape == SadaShapes.connectedBottom,
    );
    expect(top, findsOneWidget);
    expect(bottom, findsOneWidget);
    expect(tester.getRect(bottom).top - tester.getRect(top).bottom, Space.xxs);
    expect(tester.takeException(), isNull);
  });
  testWidgets('multiple learning languages keep independent shapes', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => http.Response(
        '{"userId":"member","nativeLanguages":["ar"],"learningLanguages":[{"languageCode":"en","proficiencyLevel":"BEGINNER"},{"languageCode":"fr","proficiencyLevel":"ADVANCED"}]}',
        200,
      ),
    );
    addTearDown(client.close);
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userClientProvider.overrideWithValue(
            ApiClient(
              origin: Uri.https('users.test'),
              client: client,
              accessToken: () async => 'token',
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
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: LanguageMatrixSection(userId: 'member'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Card &&
            (widget.shape == SadaShapes.connectedTop ||
                widget.shape == SadaShapes.connectedBottom),
      ),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Card && widget.shape == SadaShapes.large,
      ),
      findsNWidgets(3),
    );
    expect(tester.takeException(), isNull);
  });
}
