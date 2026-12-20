import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_share_button.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

const _sharing = MethodChannel('sadafm/profile_sharing');
const _id = '580d2198-9d28-4ae3-9c2a-42257d104fae';
const _link = 'https://sadafm.com/people/$_id';

Widget _app({
  Locale locale = const Locale('en'),
  String memberId = _id,
  bool publicProfileActions = false,
}) => MaterialApp(
  theme: SadaTheme.dark,
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    appBar: AppBar(
      actions: [
        ProfileShareButton(
          memberId,
          publicProfileActions: publicProfileActions,
        ),
      ],
    ),
  ),
);

void main() {
  test('only public member identifiers can reach the share or copy paths', () {
    expect(canShareProfile(_id), isTrue);
    for (final invalid in ['', 'a/b', '..', 'a?secret=123', '%2F', 'a\n']) {
      expect(canShareProfile(invalid), isFalse, reason: invalid);
    }
  });

  testWidgets('share sends only a member ID and popover anchor on wide RTL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    final result = Completer<bool>();
    messenger.setMockMethodCallHandler(_sharing, (call) {
      calls.add(call);
      return result.future;
    });
    final copies = <MethodCall>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copies.add(call);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(_sharing, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(_app(locale: const Locale('ar')));
    final button = find.byTooltip('مشاركة الملف الشخصي');
    final center = tester.getCenter(button);
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'share');
    expect(calls.single.arguments, {
      'profileId': _id,
      'anchorX': center.dx,
      'anchorY': center.dy,
    });
    result.complete(true);
    await tester.pumpAndSettle();
    expect(copies, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android public sharing groups Copy link with native Share', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final native = <MethodCall>[];
    final copies = <MethodCall>[];
    messenger.setMockMethodCallHandler(_sharing, (call) async {
      native.add(call);
      return true;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copies.add(call);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(_sharing, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.pumpWidget(_app(publicProfileActions: true));
    final trigger = find.byTooltip('Share profile');
    expect(find.text('Copy link'), findsNothing);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(native, isEmpty);
    expect(copies, isEmpty);
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(copies.single.arguments, {'text': _link});
    expect(native, isEmpty);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share profile'));
    await tester.pumpAndSettle();
    expect(native.single.method, 'share');
    expect((native.single.arguments as Map)['profileId'], _id);
    expect(copies, hasLength(1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('iOS public share opens native sheet directly', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_sharing, (call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_sharing, null));
    await tester.pumpWidget(_app(publicProfileActions: true));
    await tester.tap(find.byTooltip('Share profile'));
    await tester.pumpAndSettle();
    expect(calls.single.method, 'share');
    expect(find.text('Copy link'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (final pluginMissing in [false, true]) {
    testWidgets('clipboard fallback when share cannot launch (missing: '
        '$pluginMissing)', (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_sharing, (_) async {
        if (pluginMissing) throw MissingPluginException();
        return false;
      });
      final copies = <MethodCall>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copies.add(call);
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(_sharing, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      await tester.pumpWidget(_app());
      await tester.tap(find.byTooltip('Share profile'));
      await tester.pumpAndSettle();
      expect(copies.single.arguments, {'text': _link});
      expect(find.text('Link copied.'), findsOneWidget);
    });
  }

  testWidgets('clipboard failure is not reported as a successful copy', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_sharing, (_) async => false);
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        throw PlatformException(code: 'clipboard-unavailable');
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(_sharing, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.pumpWidget(_app());
    await tester.tap(find.byTooltip('Share profile'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t copy the profile link.'), findsOneWidget);
    expect(find.text('Link copied.'), findsNothing);
  });
}
