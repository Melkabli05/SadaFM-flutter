import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/notebook_api.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/notebook_api_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/notebook_screen.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _saved = {
  'id': 'web-entry',
  'word': 'All aboard',
  'clue': 'A call to passengers',
  'categoryLabel': 'Word Clue',
  'languageCode': 'en',
  'personalNote': 'Keep my web note',
  'savedAt': 1,
  'reviewedAt': null,
};

class _Session extends AccountSession {
  @override
  Future<String?> build() async => 'account-a';

  void changeAccount() => state = const AsyncData('account-b');
}

NotebookApi _api(Future<http.Response> Function(http.Request) handler) =>
    NotebookApi(
      ApiClient(
        origin: Uri.https('api.example.com'),
        client: MockClient(handler),
        accessToken: () async => 'test-account-token',
      ),
    );

void main() {
  test(
    'uses the private account notebook and does not overwrite existing words',
    () async {
      final api = _api((request) async {
        expect(request.url.path, '/api/v1/users/me/notebook');
        expect(request.method, 'GET');
        expect(request.headers['authorization'], 'Bearer test-account-token');
        return http.Response(jsonEncode([_saved]), 200);
      });
      final entry = await api.saveWordClue('all aboard ', 'New clue', 'fr');
      expect(entry.id, 'web-entry');
      expect(entry.personalNote, 'Keep my web note');
      expect(entry.languageCode, 'en');
    },
  );

  test('saves a new reveal with the verified PUT contract', () async {
    final methods = <String>[];
    final api = _api((request) async {
      methods.add(request.method);
      if (request.method == 'GET') return http.Response('[]', 200);
      expect(request.url.pathSegments.take(5), [
        'api',
        'v1',
        'users',
        'me',
        'notebook',
      ]);
      final id = request.url.pathSegments.last;
      expect(id, matches(RegExp(r'^[A-Za-z0-9_-]+$')));
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['word'], 'All aboard');
      expect(body['clue'], 'A call to passengers');
      expect(body['categoryLabel'], 'Word Clue');
      expect(body['languageCode'], 'en');
      expect(body.containsKey('id'), isFalse);
      return http.Response(jsonEncode({...body, 'id': id}), 200);
    });
    final entry = await api.saveWordClue(
      ' All aboard ',
      'A call to passengers',
      'en',
    );
    expect(entry.word, 'All aboard');
    expect(methods, ['GET', 'PUT']);
  });

  testWidgets(
    'review and remove use server acknowledgement before changing the notebook',
    (tester) async {
      final calls = <String>[];
      final api = _api((request) async {
        calls.add('${request.method} ${request.url.path}');
        return switch (request.method) {
          'GET' => http.Response(jsonEncode([_saved]), 200),
          'POST' => http.Response(
            jsonEncode({
              ..._saved,
              'reviewedAt': DateTime.now().millisecondsSinceEpoch,
            }),
            200,
          ),
          'DELETE' => http.Response('', 204),
          _ => http.Response('', 400),
        };
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notebookApiProvider.overrideWithValue(api),
            sessionProvider.overrideWith(_Session.new),
          ],
          child: MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const NotebookScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('My notebook'), findsOneWidget);
      await tester.tap(find.text('Show saved context'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark reviewed'));
      await tester.pumpAndSettle();
      expect(find.text('You’re all caught up for today.'), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate((widget) => widget is PopupMenuButton).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing saved yet'), findsOneWidget);
      expect(calls, [
        'GET /api/v1/users/me/notebook',
        'POST /api/v1/users/me/notebook/web-entry/review',
        'DELETE /api/v1/users/me/notebook/web-entry',
      ]);
    },
  );
  testWidgets(
    'notebook source and language filters combine without new HTTP calls',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final calls = <String>[];
      final api = _api((request) async {
        calls.add(request.method);
        return http.Response(
          jsonEncode([
            {..._saved, 'reviewedAt': DateTime.now().millisecondsSinceEpoch},
            {
              ..._saved,
              'id': 'other',
              'word': 'Bonjour',
              'clue': 'French greeting',
              'languageCode': 'fr',
              'categoryLabel': 'Conversation',
              'reviewedAt': DateTime.now().millisecondsSinceEpoch,
            },
          ]),
          200,
        );
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notebookApiProvider.overrideWithValue(api),
            sessionProvider.overrideWith(_Session.new),
          ],
          child: MaterialApp(
            theme: SadaTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const NotebookScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 saved items'), findsOneWidget);
      expect(find.text('All aboard'), findsOneWidget);
      expect(find.text('Bonjour'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Conversation'));
      await tester.pumpAndSettle();
      expect(find.text('All aboard'), findsNothing);
      expect(find.text('Bonjour'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'English'));
      await tester.pumpAndSettle();
      expect(find.text('No matches'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'passengers');
      await tester.pumpAndSettle();
      expect(find.text('All aboard'), findsOneWidget);
      expect(find.text('Bonjour'), findsNothing);
      expect(calls, ['GET']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'account change removes the previous account’s editor and private notes',
    (tester) async {
      final calls = <String>[];
      final first = _api((request) async {
        calls.add(request.method);
        return http.Response(jsonEncode([_saved]), 200);
      });
      final second = _api((request) async {
        calls.add(request.method);
        return http.Response('[]', 200);
      });
      final session = _Session();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notebookApiProvider.overrideWith((ref) {
              return ref.watch(sessionProvider).value == 'account-a'
                  ? first
                  : second;
            }),
            sessionProvider.overrideWith(() => session),
          ],
          child: MaterialApp(
            theme: SadaTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const NotebookScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate((widget) => widget is PopupMenuButton).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit saved item'));
      await tester.pumpAndSettle();
      expect(find.text('Keep my web note'), findsWidgets);
      session.changeAccount();
      await tester.pumpAndSettle();
      expect(find.text('Keep my web note'), findsNothing);
      expect(find.text('Edit saved item'), findsNothing);
      expect(find.text('Nothing saved yet'), findsOneWidget);
      expect(calls, ['GET', 'GET']);
    },
  );
}
