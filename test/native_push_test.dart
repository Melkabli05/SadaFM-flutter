import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/notifications/data/native_push.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/push_registration.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/device_push_tile.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _Device implements PushDevice {
  @override
  bool configured = true;
  @override
  String platform = 'android';
  PushConsent? saved;
  bool allowed = true, failDelete = false;
  String? currentToken = 'test_token:1234567890';
  int init = 0, prompts = 0, tokenRequests = 0, deletes = 0;
  Map<String, dynamic>? initial;
  final rotations = StreamController<String>.broadcast();
  final taps = StreamController<Map<String, dynamic>>.broadcast();
  @override
  Future<void> initialize() async => init++;
  @override
  Future<PushConsent?> readConsent() async => saved;
  @override
  Future<void> saveConsent(PushConsent? consent) async => saved = consent;
  @override
  Future<bool> permission({bool request = false}) async {
    if (request) prompts++;
    return allowed;
  }

  @override
  Future<String?> token() async {
    tokenRequests++;
    return currentToken;
  }

  @override
  Future<void> deleteToken() async {
    deletes++;
    if (failDelete) throw StateError('offline');
  }

  @override
  Stream<String> get tokenChanges => rotations.stream;
  @override
  Stream<Map<String, dynamic>> get opened => taps.stream;
  @override
  Future<Map<String, dynamic>?> initialOpen() async {
    final result = initial;
    initial = null;
    return result;
  }

  Future<void> close() async {
    await rotations.close();
    await taps.close();
  }
}

const accountA = '11111111-1111-1111-1111-111111111111';
const accountB = '22222222-2222-2222-2222-222222222222';
const notice = '33333333-3333-3333-3333-333333333333';
const oldToken = 'test_token:1234567890';
const nextToken = 'test_token:9876543210';

class _Backend {
  final requests = <http.Request>[];
  bool failRegister = false, failRevoke = false;
  PushAccount account(String id) => (
    id: id,
    api: NotificationsApi(
      ApiClient(
        origin: Uri.parse('https://example.test'),
        client: MockClient((request) async {
          requests.add(request);
          final failed = request.method == 'POST' ? failRegister : failRevoke;
          return http.Response('', failed ? 503 : 204);
        }),
        accessToken: () async => id,
      ),
    ),
  );
  List<List<Object?>> get bodies => [
    for (final r in requests) [r.method, jsonDecode(r.body)],
  ];
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Device device;
  late _Backend backend;
  late PushRegistration push;
  setUp(() {
    device = _Device();
    backend = _Backend();
    push = PushRegistration(device);
  });
  tearDown(() async {
    push.dispose();
    await device.close();
  });

  test(
    'only an explicit opt-in prompts and registers the authenticated token',
    () async {
      push.bind(backend.account(accountA));
      await settle();
      expect(device.init, 0);
      expect(backend.requests, isEmpty);
      device.allowed = false;
      await push.enable();
      expect(push.status, PushStatus.denied);
      expect(device.saved, isNull);
      expect(device.tokenRequests, 0);
      device.allowed = true;
      await push.enable();
      expect(push.status, PushStatus.on);
      expect(device.prompts, 2);
      expect(device.saved, (accountId: accountA, token: oldToken));
      final request = backend.requests.single;
      expect(request.url.path, '/api/v1/notifications/push-subscriptions');
      expect(request.headers['authorization'], 'Bearer $accountA');
      expect(jsonDecode(request.body), {
        'token': oldToken,
        'platform': 'android',
      });
      push.refresh();
      await settle();
      expect(backend.requests, hasLength(1)); // No repeat POST on resume.
    },
  );

  test(
    'restore and rotate a saved token without prompting; revoke before logout',
    () async {
      device.saved = (accountId: accountA, token: oldToken);
      push.bind(backend.account(accountA));
      await settle();
      expect(device.prompts, 0);
      expect(push.status, PushStatus.on);
      device.currentToken = nextToken;
      device.rotations.add(nextToken);
      await settle();
      expect(backend.bodies, [
        [
          'POST',
          {'token': oldToken, 'platform': 'android'},
        ],
        [
          'DELETE',
          {'token': oldToken},
        ],
        [
          'POST',
          {'token': nextToken, 'platform': 'android'},
        ],
      ]);
      await push.beforeSignOut();
      expect(backend.bodies.last, [
        'DELETE',
        {'token': nextToken},
      ]);
      expect(device.saved, isNull);
      expect(device.deletes, 1);
      expect(push.optedIn, false);
    },
  );

  test(
    'ambiguous POST keeps token for revoke, retry uses same token',
    () async {
      push.bind(backend.account(accountA));
      backend.failRegister = true;
      await push.enable();
      expect(push.status, PushStatus.failed);
      expect(device.saved?.token, oldToken);
      backend.failRegister = false;
      await push.retry();
      expect(push.status, PushStatus.on);
      expect(backend.bodies[0], backend.bodies[1]);
      backend.failRevoke = true;
      await push.disable();
      expect(push.status, PushStatus.off); // Independent vendor invalidation.
      expect(device.saved, isNull);
    },
  );

  test('logout fails closed if neither backend revoke nor token invalidation works', () async {
    push.bind(backend.account(accountA));
    await push.enable();
    backend.failRevoke = true;
    device.failDelete = true;
    await expectLater(push.beforeSignOut(), throwsStateError);
    expect(device.saved?.accountId, accountA);
    expect(push.status, PushStatus.failed);
    backend.failRevoke = false;
    await push.beforeSignOut();
    expect(device.saved, isNull);
  });

  test(
    'do not register previous account token or trust a stale cold tap',
    () async {
      device.saved = (accountId: accountA, token: oldToken);
      device.initial = {
        'type': 'MESSAGING_NOTICE',
        'accountId': accountA,
        'conversationId': notice,
      };
      final opened = <PushOpen>[];
      final subscription = push.opens.listen(opened.add);
      push.bind(backend.account(accountB));
      await settle();
      expect(backend.requests, isEmpty);
      expect(device.deletes, 1);
      expect(device.saved, isNull);
      expect(push.optedIn, false);
      device.currentToken = nextToken;
      await push.enable();
      await settle();
      expect(opened, isEmpty);
      expect(
        backend.requests.single.headers['authorization'],
        'Bearer $accountB',
      );
      device.taps.add({
        'type': 'MESSAGING_NOTICE',
        'accountId': accountA,
        'conversationId': notice,
      });
      device.taps.add({
        'type': 'MESSAGING_NOTICE',
        'accountId': accountB,
        'conversationId': notice,
      });
      await settle();
      expect(opened.single, (accountId: accountB, location: '/chat/$notice'));
      await subscription.cancel();
    },
  );

  test(
    'missing APNs token waits, then retries without another permission prompt',
    () async {
      device.platform = 'ios';
      device.currentToken = null;
      push.bind(backend.account(accountA));
      await push.enable();
      expect(push.status, PushStatus.waiting);
      expect(backend.requests, isEmpty);
      device.currentToken = oldToken;
      push.refresh();
      await settle();
      expect(push.status, PushStatus.on);
      expect(device.prompts, 1);
      expect(backend.bodies.single, [
        'POST',
        {'token': oldToken, 'platform': 'ios'},
      ]);
      device.allowed = false;
      push.refresh();
      await settle();
      expect(push.status, PushStatus.denied);
      expect(backend.bodies.last, [
        'DELETE',
        {'token': oldToken},
      ]);
    },
  );

  test('accept only audited in-app destinations, never payload URLs', () {
    expect(
      pushLocation({
        'notificationId': notice,
        'type': 'ROOM_DIRECT_INVITE',
        'url': 'https://evil.test',
      }, accountA),
      '/alerts',
    );
    expect(
      pushLocation({
        'type': 'MESSAGING_NOTICE',
        'accountId': accountA,
        'conversationId': '../settings',
      }, accountA),
      isNull,
    );
    expect(
      pushLocation({
        'type': 'MESSAGING_NOTICE',
        'accountId': accountB,
        'conversationId': notice,
      }, accountA),
      isNull,
    );
    expect(
      pushLocation({'type': 'UNKNOWN', 'notificationId': notice}, accountA),
      isNull,
    );
  });

  testWidgets('device push recovery uses explicit retry and preserves intent', (
    tester,
  ) async {
    push.dispose();
    push = PushRegistration(device);
    push.bind(backend.account(accountA));
    backend.failRegister = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [pushRegistrationProvider.overrideWithValue(push)],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: DevicePushTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(device.prompts, 0);
    await tester.tap(find.byKey(const ValueKey('device-push')));
    await tester.pumpAndSettle();
    expect(push.status, PushStatus.failed);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const ValueKey('device-push')))
          .value,
      isTrue,
    );
    final retry = find.widgetWithText(TextButton, 'Try again');
    expect(retry, findsOneWidget);
    expect(tester.getSize(retry).height, greaterThanOrEqualTo(48));
    backend.failRegister = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(push.status, PushStatus.on);
    expect(device.prompts, 1);
    expect(find.text('Device registered for alerts.'), findsOneWidget);
    expect(retry, findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Arabic 320dp high contrast opt-in is not preselected', (
    tester,
  ) async {
    push.dispose();
    push = PushRegistration(device);
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    push.bind(backend.account(accountA));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [pushRegistrationProvider.overrideWithValue(push)],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.highContrastDark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(child: DevicePushTile()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tile = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey('device-push')),
    );
    expect(tile.value, false);
    expect(tile.onChanged, isNotNull);
    expect(device.prompts, 0);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(device.prompts, 1);
    expect(push.optedIn, true, reason: 'status: ${push.status}');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
