import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDatePicker, CupertinoSheetRoute;

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/quiet_hours_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _Session extends AccountSession {
  @override
  Future<String?> build() async => 'test-account';
}

Widget _app(
  MockClient client, {
  bool arabic = false,
  TargetPlatform platform = TargetPlatform.android,
}) => ProviderScope(
  overrides: [
    sessionProvider.overrideWith(_Session.new),
    userClientProvider.overrideWithValue(
      ApiClient(
        origin: Uri.https('user.test'),
        client: client,
        accessToken: () async => 'fixture',
      ),
    ),
  ],
  child: MaterialApp(
    locale: arabic ? const Locale('ar') : const Locale('en'),
    theme: (arabic ? SadaTheme.dark : SadaTheme.light).copyWith(
      platform: platform,
    ),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(arabic ? 1.8 : 1)),
      child: child!,
    ),
    home: Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          final prefs = ref.watch(accountPreferencesProvider).asData?.value;
          return prefs == null
              ? const SizedBox.shrink()
              : QuietHoursTile(value: prefs.quietHours, enabled: true);
        },
      ),
    ),
  ),
);

void main() {
  const channel = MethodChannel('sadafm/device_timezone');

  void setZone(String? zone) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => zone);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  test('reads server LocalTime strings without relabeling their timezone', () {
    final prefs = AccountPreferences.fromJson({
      'theme': 'LIGHT',
      'uiLanguage': 'en',
      'notifications': {
        'quietHours': {
          'start': '23:30:00',
          'end': '07:15:00',
          'timezone': 'Europe/Paris',
        },
      },
    }, null);
    expect(prefs.quietHours, (
      start: const TimeOfDay(hour: 23, minute: 30),
      end: const TimeOfDay(hour: 7, minute: 15),
      timezone: 'Europe/Paris',
    ));
  });

  testWidgets('cancel does not save, and set and clear send only Quiet hours', (
    tester,
  ) async {
    setZone('Africa/Casablanca');
    final changes = <Object?>[];
    Object? schedule;
    final client = MockClient((request) async {
      if (request.method == 'PATCH') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        changes.add(body);
        schedule = (body['notifications'] as Map)['quietHours'];
        expect(
          request.headers['content-type'],
          startsWith('application/merge-patch+json'),
        );
      }
      return http.Response(
        jsonEncode({
          'theme': 'LIGHT',
          'uiLanguage': 'en',
          'notifications': {'quietHours': schedule, 'privateMessages': false},
        }),
        200,
      );
    });
    addTearDown(client.close);

    Future<void> tapText(String label) async {
      final widget = find.text(label).last;
      await tester.ensureVisible(widget);
      await tester.pumpAndSettle();
      await tester.tap(widget);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tapText('Quiet hours');
    await tapText('Late night');
    await tapText('Cancel');
    expect(changes, isEmpty);
    await tapText('Quiet hours');
    await tapText('Overnight');
    await tapText('Save');
    expect(changes.single, {
      'notifications': {
        'quietHours': {
          'start': '22:00',
          'end': '07:00',
          'timezone': 'Africa/Casablanca',
        },
      },
    });
    expect(find.textContaining('Africa/Casablanca'), findsOneWidget);
    await tapText('Quiet hours');
    await tapText('Turn off quiet hours');
    expect(changes.last, {
      'notifications': {'quietHours': null},
    });
    expect(find.text('Off'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'time controls share a row on a regular phone and open the picker',
    (tester) async {
      setZone('Africa/Casablanca');
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        return http.Response('{"theme":"LIGHT","uiLanguage":"en"}', 200);
      });
      addTearDown(client.close);
      await tester.pumpWidget(_app(client));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quiet hours'));
      await tester.pumpAndSettle();

      final start = find.text('Starts at');
      final end = find.text('Ends at');
      expect(tester.getTopLeft(start).dy, tester.getTopLeft(end).dy);
      final startButton = find.byKey(const ValueKey('quiet-hours-start'));
      final endButton = find.byKey(const ValueKey('quiet-hours-end'));
      expect(tester.widget(startButton), isA<FilledButton>());
      expect(tester.getSize(startButton), tester.getSize(endButton));
      expect(tester.getSize(startButton).height, greaterThanOrEqualTo(48));
      final preset = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Overnight'),
      );
      expect(preset.selected, isTrue);
      expect(preset.showCheckmark, isTrue);
      expect(preset.shape, SadaShapes.pill);
      expect(tester.getTopLeft(start).dx, lessThan(tester.getTopLeft(end).dx));
      await tester.tap(end);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('iOS wheel selection applies only after confirmation', (
    tester,
  ) async {
    setZone('Africa/Casablanca');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final writes = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      if (request.method == 'PATCH') {
        writes.add(jsonDecode(request.body) as Map<String, dynamic>);
      }
      return http.Response('{"theme":"LIGHT","uiLanguage":"en"}', 200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(_app(client, platform: TargetPlatform.iOS));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quiet hours'));
    await tester.pumpAndSettle();
    expect(
      ModalRoute.of(tester.element(find.text('Ends at'))),
      isA<CupertinoSheetRoute<void>>(),
    );
    await tester.tap(find.text('Ends at'));
    await tester.pumpAndSettle();

    final picker = find.byKey(const ValueKey('quiet-hours-wheel'));
    expect(picker, findsOneWidget);
    expect(find.byType(TimePickerDialog), findsNothing);
    tester
        .widget<CupertinoDatePicker>(picker)
        .onDateTimeChanged(DateTime(2000, 1, 1, 8, 15));
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    await tester.tap(find.text('Ends at'));
    await tester.pumpAndSettle();
    final original = tester.widget<CupertinoDatePicker>(picker).initialDateTime;
    expect((original.hour, original.minute), (7, 0));
    tester
        .widget<CupertinoDatePicker>(picker)
        .onDateTimeChanged(DateTime(2000, 1, 1, 8, 15));
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(writes.single['notifications']['quietHours']['end'], '08:15');
    expect(tester.takeException(), isNull);
  });

  testWidgets('no timezone cannot save; large Arabic remains usable', (
    tester,
  ) async {
    setZone(null);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      return http.Response('{"theme":"DARK","uiLanguage":"ar"}', 200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(_app(client, arabic: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ساعات الهدوء'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('وقت البدء')).dy,
      lessThan(tester.getTopLeft(find.text('وقت الانتهاء')).dy),
    );
    final save = find.widgetWithText(FilledButton, 'حفظ');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    expect(
      find.text('المنطقة الزمنية غير متاحة. أعد المحاولة'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
