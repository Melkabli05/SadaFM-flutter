import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/public_resource_link.dart';
import 'package:sadafm_mobile/features/auth/presentation/widgets/account_gate.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _channel = MethodChannel('sadafm/public_resources');

Widget _app(Widget body, {Locale locale = const Locale('en')}) => ProviderScope(
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: body,
  ),
);

void main() {
  testWidgets('privacy is reachable before sign-in with large RTL text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));

    await tester.pumpWidget(
      _app(
        const AccountGate(child: Text('Signed in')),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Signed in'), findsNothing);
    final privacy = find.text('سياسة الخصوصية');
    await tester.scrollUntilVisible(privacy, 150);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    expect(calls.single.method, 'open');
    expect(calls.single.arguments, 'privacy');
    expect(tester.takeException(), isNull);
  });

  testWidgets('browser failure lets the user copy only the public link', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final clipboard = <Object?>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      expect(call.method, 'open');
      expect(call.arguments, 'about');
      return false;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard.add((call.arguments as Map)['text']);
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(_channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.pumpWidget(
      _app(const Scaffold(body: PublicResourceLink(PublicResource.about))),
    );
    await tester.tap(find.text('About SadaFM'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t open the browser.'), findsOneWidget);
    expect(clipboard, isEmpty);
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(clipboard, ['https://sadafm.com/about']);
  });
}
