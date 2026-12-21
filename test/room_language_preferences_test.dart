import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

void main() {
  test('the latest room filter survives an in-flight unrelated save', () async {
    final writes = <Object?>[];
    final release = Completer<void>();
    final started = Completer<void>();
    final saved = <String, dynamic>{
      'theme': 'LIGHT',
      'uiLanguage': 'en',
      'roomLanguages': ['en'],
    };
    final client = MockClient((request) async {
      if (request.method == 'PATCH') {
        final data = jsonDecode(request.body) as Map<String, dynamic>;
        writes.add(data);
        if (data.containsKey('notifications')) {
          started.complete();
          await release.future;
        }
        saved.addAll(data);
      }
      return http.Response(jsonEncode(saved), 200);
    });
    addTearDown(client.close);
    final container = ProviderContainer(
      overrides: [
        userClientProvider.overrideWithValue(
          ApiClient(
            origin: Uri.https('preferences.test'),
            client: client,
            accessToken: () async => 'fixture',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(accountPreferencesProvider, (_, _) {});
    await container.read(accountPreferencesProvider.future);
    final controller = container.read(accountPreferencesProvider.notifier);
    final alert = controller.savePreferences(
      notification: 'commentReply',
      enabled: false,
    );
    await started.future;
    final first = controller.saveRoomLanguage('fr');
    final last = controller.saveRoomLanguage(null);
    release.complete();
    await Future.wait([alert, first, last]);

    expect(writes, [
      {
        'notifications': {'commentReply': false},
      },
      {'roomLanguages': <String>[]},
    ]);
    final result = await container.read(accountPreferencesProvider.future);
    expect(result.roomLanguages, isEmpty);
    expect(result.commentReply, isFalse);
  });
}
