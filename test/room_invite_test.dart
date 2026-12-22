import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_invite_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

Map<String, dynamic> _person(
  String id,
  String name,
  String username,
  String language,
) => {
  'id': id,
  'displayName': name,
  'username': username,
  'nativeLanguage': language,
  'avatarUrl': null,
  'followedByMe': false,
};

void main() {
  testWidgets('invite search excludes self and retries a failed room invite', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final requests = <http.Request>[];
    var inviteAttempts = 0;
    final transport = MockClient((request) async {
      requests.add(request);
      expect(request.headers['authorization'], 'Bearer token');
      if (request.url.path == '/api/v1/users/search') {
        expect(request.method, 'GET');
        expect(request.url.queryParameters, {'q': 'ha', 'size': '20'});
        return http.Response(
          jsonEncode([
            _person('me', 'Sam', 'sam', 'en'),
            _person('guest', 'Hana', 'hana', 'fr'),
          ]),
          200,
        );
      }
      if (request.url.path == '/api/v1/voice-rooms/room/invites') {
        inviteAttempts++;
        expect(request.method, 'POST');
        expect(jsonDecode(request.body), {'targetUserId': 'guest'});
        return inviteAttempts == 1
            ? http.Response('', 503)
            : http.Response('', 204);
      }
      return http.Response('', 404);
    });
    addTearDown(transport.close);
    final api = ApiClient(
      origin: Uri.https('service.test'),
      client: transport,
      accessToken: () async => 'token',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userClientProvider.overrideWithValue(api),
          roomClientProvider.overrideWithValue(api),
          configurationProvider.overrideWithValue(
            const MobileConfiguration(
              '',
              '',
              '',
              'https://service.test',
              'https://service.test',
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: RoomInviteSheet(
              myId: 'me',
              onInvite: (memberId) async {
                await RoomApi(api).inviteToRoom('room', memberId);
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('ابحث بالاسم أو اسم المستخدم لإرسال دعوة.'),
      findsOneWidget,
    );
    expect(requests, isEmpty);

    await tester.enterText(find.byType(TextField), 'ha');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Hana'), findsOneWidget);
    expect(find.text('Sam'), findsNothing);
    expect(requests.first.url.queryParameters, {'q': 'ha', 'size': '20'});

    await tester.tap(find.text('أرسل دعوة'));
    await tester.pumpAndSettle();
    expect(inviteAttempts, 1);
    expect(find.text('Hana'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(inviteAttempts, 2);
    expect(find.text('تم إرسال طلب دعوة الغرفة.'), findsOneWidget);
    expect(find.text('أرسل دعوة'), findsNothing);
    expect(find.text('تمت الدعوة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
