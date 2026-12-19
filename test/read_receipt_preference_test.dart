import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

http.Response _response(bool sharing) => http.Response(
  jsonEncode({
    'theme': 'LIGHT',
    'uiLanguage': 'en',
    'privacy': {'showReadReceipts': sharing},
  }),
  200,
);

void main() {
  test(
    'receipt consent needs confirmation and is suspended during disable',
    () async {
      final updates = <Object?>[];
      var pending = Completer<http.Response>();
      final client = MockClient((request) async {
        if (request.method == 'GET') return _response(false);
        updates.add(jsonDecode(request.body));
        return pending.future;
      });
      addTearDown(client.close);
      final providers = ProviderContainer(
        overrides: [
          userClientProvider.overrideWithValue(
            ApiClient(
              origin: Uri.https('user.test'),
              client: client,
              accessToken: () async => 'fixture',
            ),
          ),
        ],
      );
      addTearDown(providers.dispose);
      final receipt = providers.listen(readReceiptSharingProvider, (_, _) {});
      addTearDown(receipt.close);
      expect(receipt.read(), isFalse);
      await providers.read(accountPreferencesProvider.future);
      final controller = providers.read(accountPreferencesProvider.notifier);
      final enabling = controller.savePreferences(showReadReceipts: true);
      expect(receipt.read(), isFalse);
      pending.complete(_response(true));
      await enabling;
      expect(receipt.read(), isTrue);

      pending = Completer<http.Response>();
      final disabling = controller.savePreferences(showReadReceipts: false);
      expect(receipt.read(), isFalse);
      expect(providers.read(accountPreferencesProvider).asData, isNotNull);
      pending.complete(_response(false));
      await disabling;
      expect(receipt.read(), isFalse);
      expect(updates, [
        {
          'privacy': {'showReadReceipts': true},
        },
        {
          'privacy': {'showReadReceipts': false},
        },
      ]);
    },
  );
}
