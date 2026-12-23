import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';

import 'support/account_journey.dart';

class _RecordingLogin extends TestLogin {
  final requests = <bool>[];
  Completer<String>? pending;

  @override
  Future<String> signIn({bool createAccount = false}) {
    requests.add(createAccount);
    return (pending = Completer<String>()).future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'native signup opens the signup screen using the same auth flow',
    () async {
      const channel = MethodChannel('auth0.com/auth0_flutter/web_auth');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        throw PlatformException(
          code: 'test-stop',
          message: 'No real authentication.',
        );
      });

      final auth = NativeAuth(TestLogin().config);
      for (final create in [false, true]) {
        await expectLater(
          auth.signIn(createAccount: create),
          throwsA(isA<Exception>()),
        );
      }

      expect(calls.map((call) => call.method), [
        'webAuth#login',
        'webAuth#login',
      ]);
      final signIn = calls[0].arguments as Map;
      final signUp = calls[1].arguments as Map;
      expect(signIn['parameters'], isEmpty);
      expect(signUp['parameters'], {
        'screen_hint': 'signup',
        'prompt': 'login',
      });
      for (final options in [signIn, signUp]) {
        expect(options['scheme'], MobileConfiguration.scheme);
        expect(options['audience'], 'aud');
        expect(options['useDPoP'], isTrue);
      }
    },
  );

  testWidgets(
    'welcome shows an example room without offering unauthenticated joining',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);

      final login = _RecordingLogin();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            configurationProvider.overrideWithValue(login.config),
            nativeAuthProvider.overrideWithValue(login),
          ],
          child: const SadaApp(),
        ),
      );
      await tester.pumpAndSettle();
      final preview = find.byKey(const ValueKey('welcome-room-preview'));
      expect(
        tester
            .getSize(find.byKey(const ValueKey('welcome-portrait-stage')))
            .height,
        58,
      );
      expect(
        find
            .descendant(of: preview, matching: find.text('Example voice room'))
            .hitTestable(),
        findsOneWidget,
      );
      expect(
        find.descendant(of: preview, matching: find.text('English practice')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: preview, matching: find.byType(Image)),
        findsNWidgets(3),
      );
      expect(
        find.descendant(of: preview, matching: find.text('Join room')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('account-entry-sign-in')).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('account-entry-create')).hitTestable(),
        findsOneWidget,
      );
      expect(login.requests, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dark editorial welcome puts sign-in beside the headline', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final login = _RecordingLogin();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          configurationProvider.overrideWithValue(login.config),
          nativeAuthProvider.overrideWithValue(login),
        ],
        child: const SadaApp(),
      ),
    );
    await tester.pumpAndSettle();

    final preview = find.byKey(const ValueKey('welcome-room-preview'));
    expect(
      tester
          .getSize(find.byKey(const ValueKey('welcome-portrait-stage')))
          .height,
      greaterThanOrEqualTo(160),
    );
    final signIn = find.byKey(const ValueKey('account-entry-sign-in'));
    final create = find.byKey(const ValueKey('account-entry-create'));
    expect(
      tester.getBottomLeft(signIn).dy,
      lessThan(tester.getTopLeft(preview).dy),
    );
    expect(
      tester.getBottomLeft(preview).dy,
      lessThanOrEqualTo(tester.getTopLeft(create).dy),
    );
    expect(tester.getSize(signIn), const Size.square(108));
    expect(tester.getSize(create).height, greaterThanOrEqualTo(48));
    expect(create.hitTestable(), findsOneWidget);
    expect(signIn.hitTestable(), findsOneWidget);
    final theme = Theme.of(tester.element(signIn));
    expect(find.text('SadaFM'), findsOneWidget);
    final logo = tester.widget<Image>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/brand/mark_dark.png',
      ),
    );
    expect(logo.color, isNull);
    expect(logo.excludeFromSemantics, isTrue);
    final brand = SadaTheme.dark.colorScheme;
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF101010));
    expect(theme.colorScheme.surface, const Color(0xFF101010));
    final style = tester.widget<FilledButton>(signIn).style!;
    expect(style.shape!.resolve({}), const CircleBorder());
    expect(style.backgroundColor!.resolve({}), brand.primary);
    expect(style.foregroundColor!.resolve({}), brand.onPrimary);
    final createStyle = tester.widget<FilledButton>(create).style!;
    expect(createStyle.backgroundColor!.resolve({}), brand.tertiaryContainer);
    expect(createStyle.foregroundColor!.resolve({}), brand.onTertiaryContainer);
    expect(
      tester.widget<Text>(find.text('Example voice room')).style!.color,
      brand.secondary,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'wide welcome splits actions from artwork and reflows on a phone',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final login = _RecordingLogin();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            configurationProvider.overrideWithValue(login.config),
            nativeAuthProvider.overrideWithValue(login),
          ],
          child: const SadaApp(),
        ),
      );
      await tester.pumpAndSettle();
      final wide = find.byKey(const ValueKey('welcome-wide-layout'));
      final signIn = find.byKey(const ValueKey('account-entry-sign-in'));
      final create = find.byKey(const ValueKey('account-entry-create'));
      final preview = find.byKey(const ValueKey('welcome-room-preview'));
      expect(wide, findsOneWidget);
      expect(
        tester.getRect(signIn).right,
        lessThan(tester.getRect(preview).left),
      );
      expect(
        tester.getRect(create).right,
        lessThan(tester.getRect(preview).left),
      );
      expect(tester.getSize(signIn).height, greaterThanOrEqualTo(56));
      expect(signIn.hitTestable(), findsOneWidget);
      expect(create.hitTestable(), findsOneWidget);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(wide, findsNothing);
      expect(tester.getSize(signIn), const Size.square(108));
      expect(create.hitTestable(), findsOneWidget);
      expect(login.requests, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'large Arabic welcome keeps account actions visible before supporting copy',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ar')];
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(
            highContrast: true,
            disableAnimations: true,
          );
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAllTestValues();
      });
      final login = _RecordingLogin();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            configurationProvider.overrideWithValue(login.config),
            nativeAuthProvider.overrideWithValue(login),
          ],
          child: const SadaApp(),
        ),
      );
      await tester.pumpAndSettle();
      for (final key in ['account-entry-sign-in', 'account-entry-create']) {
        final action = find.byKey(ValueKey(key));
        expect(action.hitTestable(), findsOneWidget);
        expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      }
      expect(login.requests, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  for (final reduceMotion in [false, true]) {
    testWidgets('artwork settles once (reduce motion: $reduceMotion)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reduceMotion);
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAllTestValues();
      });
      final login = _RecordingLogin();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            configurationProvider.overrideWithValue(login.config),
            nativeAuthProvider.overrideWithValue(login),
          ],
          child: const SadaApp(),
        ),
      );
      for (var frame = 0; frame < 5; frame++) {
        await tester.pump();
      }
      final signIn = find.byKey(const ValueKey('account-entry-sign-in'));
      final stage = find.byKey(const ValueKey('welcome-portrait-stage'));
      Finder picture(String name) => find.descendant(
        of: stage,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(name),
        ),
      );
      final hero = picture('welcome-conversation.webp');
      final satellite = picture('chadia.jpg');
      final arrow = find.descendant(
        of: signIn,
        matching: find.byIcon(Icons.arrow_forward_rounded),
      );
      expect(signIn.hitTestable(), findsOneWidget);
      expect(
        find.byKey(const ValueKey('account-entry-create')).hitTestable(),
        findsOneWidget,
      );
      final shape = tester.widget<FilledButton>(signIn).style!.shape!;
      final heroStart = tester.getCenter(hero);
      final satelliteStart = tester.getCenter(satellite);
      await tester.pump(const Duration(milliseconds: 70));
      expect(tester.getCenter(satellite), satelliteStart);
      if (reduceMotion) {
        expect(tester.getCenter(hero), heroStart);
        expect(shape.resolve({WidgetState.pressed}), const CircleBorder());
      } else {
        expect(tester.getCenter(hero).dy, lessThan(heroStart.dy));
        expect(
          shape.resolve({WidgetState.pressed}),
          isA<RoundedRectangleBorder>(),
        );
      }
      await tester.pump(const Duration(milliseconds: 450));
      final settled = tester.getCenter(satellite);
      if (!reduceMotion) expect(settled.dy, lessThan(satelliteStart.dy));
      final restArrow = tester.getCenter(arrow);
      final gesture = await tester.startGesture(tester.getCenter(signIn));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));
      if (reduceMotion) {
        expect(tester.getCenter(arrow), restArrow);
      } else {
        expect(tester.getCenter(arrow).dx, greaterThan(restArrow.dx));
      }
      await gesture.cancel();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.getCenter(arrow), restArrow);
      expect(tester.getCenter(satellite), settled);
      expect(login.requests, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'sign-in and signup are visible at 320dp and handle an interrupted attempt',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.localesTestValue = const [Locale('ar')];
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAllTestValues();
      });

      final login = _RecordingLogin();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            configurationProvider.overrideWithValue(login.config),
            nativeAuthProvider.overrideWithValue(login),
          ],
          child: const SadaApp(),
        ),
      );
      await tester.pumpAndSettle();

      final signIn = find.byKey(const ValueKey('account-entry-sign-in'));
      final create = find.byKey(const ValueKey('account-entry-create'));
      expect(Directionality.of(tester.element(signIn)), TextDirection.rtl);
      for (final action in [signIn, create]) {
        expect(action.hitTestable(), findsOneWidget);
        expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      }
      await tester.tap(create);
      await tester.pump();
      expect(login.requests, [true]);
      expect(tester.widget<FilledButton>(signIn).onPressed, isNull);
      expect(tester.widget<FilledButton>(create).onPressed, isNull);

      login.pending!.completeError(StateError('Test interruption'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(signIn).onPressed, isNotNull);
      expect(tester.widget<FilledButton>(create).onPressed, isNotNull);
      await tester.tap(signIn);
      await tester.pump();
      expect(login.requests, [true, false]);
      expect(tester.takeException(), isNull);
    },
  );
}
