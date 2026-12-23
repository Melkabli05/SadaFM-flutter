import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

void main() {
  testWidgets('speaking cues stay visible on both stage surfaces', (
    tester,
  ) async {
    for (final theme in [SadaTheme.light, SadaTheme.dark]) {
      for (final contrast in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            themeAnimationDuration: Duration.zero,
            home: MediaQuery(
              data: MediaQueryData(highContrast: contrast),
              child: Builder(
                builder: (context) {
                  final ink = SadaEnergy.speaking(context);
                  final colors = theme.colorScheme;
                  expect(
                    _contrast(ink, colors.surface),
                    greaterThanOrEqualTo(3),
                  );
                  expect(
                    _contrast(ink, colors.primaryContainer),
                    greaterThanOrEqualTo(3),
                  );
                  if (contrast) expect(ink, colors.primary);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
      }
    }
  });

  testWidgets('event highlights fade once and honor accessibility settings', (
    tester,
  ) async {
    const label = ValueKey('energy-child');
    Future<void> show(
      DateTime eventAt, {
      bool reduced = false,
      bool highContrast = false,
    }) => tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: reduced,
            highContrast: highContrast,
          ),
          child: SadaEnergyMark(
            eventAt: eventAt,
            accent: SadaEnergy.guava,
            child: const SizedBox.square(key: label, dimension: 24),
          ),
        ),
      ),
    );
    final mark = find.descendant(
      of: find.byType(SadaEnergySweep),
      matching: find.byType(CustomPaint),
    );
    await show(DateTime.now());
    await tester.pump(const Duration(milliseconds: 120));
    expect(mark, findsOneWidget);
    await tester.pump(SadaMotion.extended);
    expect(mark, findsNothing);
    await show(DateTime.now().subtract(const Duration(seconds: 15)));
    expect(mark, findsNothing);
    await show(DateTime.now(), reduced: true);
    expect(mark, findsNothing);
    await show(DateTime.now(), highContrast: true);
    expect(mark, findsNothing);
    expect(find.byKey(label), findsOneWidget);
  });

  testWidgets('audio onset plays once without moving the cue content', (
    tester,
  ) async {
    const icon = ValueKey('audio-content');
    Future<void> show(bool speaking, {bool reduced = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Center(
                child: SadaEnergySweep(
                  active: speaking,
                  accent: SadaEnergy.electricAqua,
                  strokeWidth: 2,
                  child: const SizedBox.square(key: icon, dimension: 40),
                ),
              ),
            ),
          ),
        );

    final paint = find.descendant(
      of: find.byType(SadaEnergySweep),
      matching: find.byType(CustomPaint),
    );
    await show(false);
    final idleBounds = tester.getRect(find.byKey(icon));
    expect(paint, findsNothing);
    await show(true);
    await tester.pump(const Duration(milliseconds: 150));
    expect(paint, findsOneWidget);
    expect(tester.getRect(find.byKey(icon)), idleBounds);
    await tester.pump(SadaMotion.extended);
    await show(true);
    expect(paint, findsNothing);
    await show(false);
    await show(true);
    expect(paint, findsOneWidget);
    await show(true, reduced: true);
    expect(paint, findsNothing);
    expect(tester.getRect(find.byKey(icon)), idleBounds);
  });

  testWidgets('arrival runs only for the same newly confirmed state', (
    tester,
  ) async {
    Future<void> show(String id, bool ready, {bool reduced = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Center(
                child: SadaStateArrival(
                  identity: id,
                  ready: ready,
                  accent: SadaEnergy.guava,
                  child: const SizedBox(width: 80, height: 24),
                ),
              ),
            ),
          ),
        );
    final sweep = find.descendant(
      of: find.byType(SadaStateArrival),
      matching: find.byType(CustomPaint),
    );
    await show('a', true);
    expect(sweep, findsNothing);
    await show('a', false);
    expect(sweep, findsNothing);
    await show('a', true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(sweep, findsOneWidget);
    await tester.pump(SadaMotion.extended);
    await show('a', true);
    expect(sweep, findsNothing);
    await show('a', false);
    await show('b', true);
    expect(sweep, findsNothing);
    await show('b', false, reduced: true);
    await show('b', true, reduced: true);
    expect(sweep, findsNothing);
  });

  test('motion tokens define a shared expressive timing scale', () {
    expect(SadaMotion.instant, Duration.zero);
    expect(SadaMotion.fast, const Duration(milliseconds: 100));
    expect(SadaMotion.standard, const Duration(milliseconds: 200));
    expect(SadaMotion.emphasized, const Duration(milliseconds: 300));
    expect(SadaMotion.extended, const Duration(milliseconds: 450));
    expect(SadaMotion.spatialCurve, Curves.easeOutCubic);
    expect(SadaMotion.effectsCurve, Curves.easeInOutCubic);
  });

  test('app themes use official Material 3 Expressive button variants', () {
    for (final theme in [SadaTheme.light, SadaTheme.dark]) {
      expect(theme.useMaterial3, isTrue);
      expect(theme.filledButtonTheme.variant, StyleVariant.material3Expressive);
      expect(
        theme.outlinedButtonTheme.variant,
        StyleVariant.material3Expressive,
      );
      expect(
        theme.elevatedButtonTheme.variant,
        StyleVariant.material3Expressive,
      );
      expect(theme.iconButtonTheme.variant, StyleVariant.material3Expressive);
      expect(theme.textButtonTheme.variant, StyleVariant.material3Expressive);
      expect(
        theme.floatingActionButtonTheme.variant,
        StyleVariant.material3Expressive,
      );
      expect(theme.typography.englishLike.titleMediumEmphasized, isNotNull);
      expect(theme.typography.tall.bodyMediumEmphasized, isNotNull);
    }
  });

  test('platform typography separates headings, content and controls', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      final ios = platform == TargetPlatform.iOS;
      for (final brightness in Brightness.values) {
        final theme = SadaTheme.build(brightness, platform: platform);
        final typography = theme.typography;
        final text = ThemeData.localize(
          theme,
          typography.englishLike,
        ).textTheme;
        final buttons = theme.filledButtonTheme.style!;
        for (final (style, size, weight) in [
          (theme.appBarTheme.titleTextStyle, 22, FontWeight.w600),
          (text.titleLarge, 22, FontWeight.w400),
          (theme.dialogTheme.titleTextStyle, ios ? 17 : 16, FontWeight.w600),
          (text.roomTitle, ios ? 17 : 16, FontWeight.w500),
          (text.profileName, ios ? 17 : 16, FontWeight.w600),
          (text.bodyLarge, ios ? 17 : 16, FontWeight.w400),
          (text.bodyMedium, ios ? 15 : 14, FontWeight.w400),
          (text.labelLarge, ios ? 15 : 14, FontWeight.w500),
          (
            theme.navigationBarTheme.labelTextStyle!.resolve({}),
            12,
            FontWeight.w500,
          ),
        ]) {
          expect(style?.fontSize, size);
          expect(style?.fontWeight, weight);
        }
        // Expressive buttons select their own typography for each size.
        expect(buttons.textStyle, isNull);
        expect(buttons.minimumSize!.resolve({}), const Size(48, 48));
        expect(text.sectionTitle?.fontSize, ios ? 17 : 16);
        expect(text.onboardingHeadline?.fontSize, ios ? 22 : 24);
        expect(text.brandTitle?.fontWeight, FontWeight.w700);
        expect(text.displaySmall?.height, 1.22);
        expect(text.headlineLarge?.letterSpacing, 0);
        expect(theme.appBarTheme.toolbarHeight, 56);
        expect(theme.navigationBarTheme.height, 64);
        expect(theme.listTileTheme.minTileHeight, 56);
        expect(theme.listTileTheme.titleTextStyle?.fontSize, ios ? 15 : 14);
        expect(theme.listTileTheme.subtitleTextStyle?.fontSize, ios ? 13 : 12);
        expect(theme.inputDecorationTheme.constraints?.minHeight, 48);
        expect(theme.searchBarTheme.constraints?.minHeight, 56);
        expect(
          text.bodyLarge?.fontFamily,
          ios ? 'CupertinoSystemText' : 'Roboto',
        );
      }
    }
  });

  test('room type retains native reading sizes and compact chrome', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      final ios = platform == TargetPlatform.iOS;
      for (final contrast in SadaContrast.values) {
        final theme = SadaTheme.build(
          Brightness.light,
          platform: platform,
          contrast: contrast,
        );
        for (final geometry in [
          theme.typography.englishLike,
          theme.typography.dense,
          theme.typography.tall,
        ]) {
          final text = ThemeData.localize(theme, geometry).textTheme;
          expect(text.roomSheetTitle?.fontSize, ios ? 17 : 16);
          expect(text.roomSectionTitle?.fontSize, ios ? 15 : 14);
          expect(text.roomPersonName?.fontSize, 12);
          expect(text.roomActivityPrompt?.fontSize, ios ? 15 : 14);
          expect(text.bodyMedium?.fontSize, ios ? 15 : 14);
          expect(text.roomActivityPrompt?.fontWeight, FontWeight.w500);
          expect(text.bodyMedium?.height, closeTo(ios ? 20 / 15 : 1.43, .01));
          expect(
            text.bodyMediumEmphasized?.fontSize,
            text.bodyMedium?.fontSize,
          );
          expect(text.bodyMediumEmphasized?.height, text.bodyMedium?.height);
          expect(
            theme.filledButtonTheme.style!.minimumSize!.resolve({}),
            const Size(48, 48),
          );
        }
      }
    }
  });

  testWidgets('native button sizes retain their localized type and scaling', (
    tester,
  ) async {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      final ios = platform == TargetPlatform.iOS;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.build(Brightness.dark, platform: platform),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: Column(
                children: [
                  FilledButton(onPressed: () {}, child: const Text('Small')),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      sizeVariant: ButtonSizeVariant.medium,
                    ),
                    onPressed: () {},
                    child: const Text('Medium'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final small = tester.element(find.text('Small'));
      final medium = tester.element(find.text('Medium'));
      expect(DefaultTextStyle.of(small).style.fontSize, ios ? 15 : 14);
      expect(DefaultTextStyle.of(medium).style.fontSize, ios ? 17 : 16);
      expect(MediaQuery.textScalerOf(medium).scale(17), 34);
      expect(tester.takeException(), isNull);
    }
  });

  test(
    'window modes use the available width rather than device categories',
    () {
      expect(SadaLayout.modeForWidth(599), SadaWindowMode.compact);
      expect(SadaLayout.modeForWidth(600), SadaWindowMode.medium);
      expect(SadaLayout.modeForWidth(839), SadaWindowMode.medium);
      expect(SadaLayout.modeForWidth(840), SadaWindowMode.expanded);
      expect(SadaLayout.pageInset(320), Space.sm);
      expect(SadaLayout.pageInset(390), Space.md);
      expect(SadaLayout.pageInset(600), Space.lg);
      expect(SadaLayout.pageInset(1024), 92);
    },
  );

  testWidgets('person avatars do not repeat adjacent names in semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListTile(leading: PersonAvatar('Alex'), title: Text('Alex')),
        ),
      ),
    );

    expect(tester.getSemantics(find.byType(ListTile)).label, 'Alex');
    semantics.dispose();
  });

  test('semantic text and control colors meet contrast targets', () {
    for (final theme in [
      SadaTheme.light,
      SadaTheme.dark,
      SadaTheme.mediumContrastLight,
      SadaTheme.mediumContrastDark,
      SadaTheme.highContrastLight,
      SadaTheme.highContrastDark,
    ]) {
      final scheme = theme.colorScheme;
      for (final (role, foreground, background) in [
        ('primary', scheme.onPrimary, scheme.primary),
        (
          'primary container',
          scheme.onPrimaryContainer,
          scheme.primaryContainer,
        ),
        ('secondary', scheme.onSecondary, scheme.secondary),
        (
          'secondary container',
          scheme.onSecondaryContainer,
          scheme.secondaryContainer,
        ),
        ('tertiary', scheme.onTertiary, scheme.tertiary),
        (
          'tertiary container',
          scheme.onTertiaryContainer,
          scheme.tertiaryContainer,
        ),
        ('error', scheme.onError, scheme.error),
        ('error container', scheme.onErrorContainer, scheme.errorContainer),
        ('legacy background', _onBackground(scheme), _background(scheme)),
        ('surface', scheme.onSurface, scheme.surface),
        ('surface lowest', scheme.onSurface, scheme.surfaceContainerLowest),
        ('surface low', scheme.onSurface, scheme.surfaceContainerLow),
        ('surface container', scheme.onSurface, scheme.surfaceContainer),
        ('surface high', scheme.onSurface, scheme.surfaceContainerHigh),
        ('surface highest', scheme.onSurface, scheme.surfaceContainerHighest),
        ('surface variant', scheme.onSurfaceVariant, _surfaceVariant(scheme)),
        ('inverse surface', scheme.onInverseSurface, scheme.inverseSurface),
        ('primary fixed', scheme.onPrimaryFixed, scheme.primaryFixed),
        ('primary fixed dim', scheme.onPrimaryFixed, scheme.primaryFixedDim),
        (
          'primary fixed variant',
          scheme.onPrimaryFixedVariant,
          scheme.primaryFixed,
        ),
        (
          'primary fixed dim variant',
          scheme.onPrimaryFixedVariant,
          scheme.primaryFixedDim,
        ),
        ('secondary fixed', scheme.onSecondaryFixed, scheme.secondaryFixed),
        (
          'secondary fixed dim',
          scheme.onSecondaryFixed,
          scheme.secondaryFixedDim,
        ),
        (
          'secondary fixed variant',
          scheme.onSecondaryFixedVariant,
          scheme.secondaryFixed,
        ),
        (
          'secondary fixed dim variant',
          scheme.onSecondaryFixedVariant,
          scheme.secondaryFixedDim,
        ),
        ('tertiary fixed', scheme.onTertiaryFixed, scheme.tertiaryFixed),
        ('tertiary fixed dim', scheme.onTertiaryFixed, scheme.tertiaryFixedDim),
        (
          'tertiary fixed variant',
          scheme.onTertiaryFixedVariant,
          scheme.tertiaryFixed,
        ),
        (
          'tertiary fixed dim variant',
          scheme.onTertiaryFixedVariant,
          scheme.tertiaryFixedDim,
        ),
      ]) {
        expect(
          _contrast(foreground, background),
          greaterThanOrEqualTo(4.5),
          reason: '$role text contrast',
        );
      }
      expect(
        _contrast(scheme.outline, scheme.surface),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(scheme.primary, scheme.primaryContainer),
        greaterThanOrEqualTo(3),
      );
    }
  });

  test('Ocean, Coral and Iris match the shared light and dark palette', () {
    final light = SadaTheme.light.colorScheme;
    final dark = SadaTheme.dark.colorScheme;

    expect(light.primary, const Color(0xff005c66));
    expect(light.onPrimary, const Color(0xffffffff));
    expect(light.primaryContainer, const Color(0xffd3f4f6));
    expect(light.onPrimaryContainer, const Color(0xff004850));
    expect(light.secondary, const Color(0xffb54e3e));
    expect(light.onSecondary, const Color(0xffffffff));
    expect(light.secondaryContainer, const Color(0xffffe1d9));
    expect(light.onSecondaryContainer, const Color(0xff84342b));
    expect(light.tertiary, const Color(0xff65549b));
    expect(light.onTertiary, const Color(0xffffffff));
    expect(light.tertiaryContainer, const Color(0xffeeeaff));
    expect(light.onTertiaryContainer, const Color(0xff4f387c));
    expect(light.surface, const Color(0xfff7fafa));
    expect(light.surfaceContainer, const Color(0xffeff4f4));
    expect(light.onSurface, const Color(0xff142324));
    expect(light.onSurfaceVariant, const Color(0xff42585c));
    expect(light.inversePrimary, const Color(0xff9aeaf5));

    expect(dark.primary, const Color(0xff9aeaf5));
    expect(dark.onPrimary, const Color(0xff00363e));
    expect(dark.primaryContainer, const Color(0xff16434b));
    expect(dark.onPrimaryContainer, const Color(0xffc0f1f6));
    expect(dark.secondary, const Color(0xffffb49f));
    expect(dark.onSecondary, const Color(0xff511e16));
    expect(dark.secondaryContainer, const Color(0xff66382e));
    expect(dark.onSecondaryContainer, const Color(0xffffd9ce));
    expect(dark.tertiary, const Color(0xffd1bfff));
    expect(dark.onTertiary, const Color(0xff372054));
    expect(dark.tertiaryContainer, const Color(0xff413563));
    expect(dark.onTertiaryContainer, const Color(0xfff1e8ff));
    expect(dark.surface, const Color(0xff10191c));
    expect(dark.surfaceContainer, const Color(0xff202d32));
    expect(dark.onSurface, const Color(0xffe1eef0));
    expect(dark.onSurfaceVariant, const Color(0xffadc3c8));
    expect(dark.inversePrimary, const Color(0xff005c66));

    for (final scheme in [light, dark]) {
      expect(scheme.primaryFixed, const Color(0xffd3f4f6));
      expect(scheme.primaryFixedDim, const Color(0xff9aeaf5));
      expect(scheme.onPrimaryFixed, const Color(0xff00363e));
      expect(scheme.onPrimaryFixedVariant, const Color(0xff16434b));
      expect(scheme.secondaryFixed, const Color(0xffffe1d9));
      expect(scheme.secondaryFixedDim, const Color(0xffffb49f));
      expect(scheme.onSecondaryFixed, const Color(0xff84342b));
      expect(scheme.onSecondaryFixedVariant, const Color(0xff66382e));
      expect(scheme.tertiaryFixed, const Color(0xffeeeaff));
      expect(scheme.tertiaryFixedDim, const Color(0xffd1bfff));
      expect(scheme.onTertiaryFixed, const Color(0xff372054));
      expect(scheme.onTertiaryFixedVariant, const Color(0xff413563));
      expect(scheme.surfaceTint, scheme.primary);
    }
    expect(
      SadaTheme.light.navigationBarTheme.indicatorColor,
      light.primaryContainer,
    );
    expect(
      SadaTheme.dark.navigationBarTheme.indicatorColor,
      dark.primaryContainer,
    );
    expect(SadaTheme.light.chipTheme.selectedColor, light.primaryContainer);
    expect(SadaTheme.dark.chipTheme.selectedColor, dark.primaryContainer);
  });

  test('neutral surfaces and error roles match the shared theme', () {
    final light = SadaTheme.light.colorScheme;
    final dark = SadaTheme.dark.colorScheme;
    for (final (actual, expected) in [
      (light.surfaceDim, 0xffe0e9ea),
      (dark.surfaceDim, 0xff10191c),
      (light.surfaceBright, 0xffffffff),
      (dark.surfaceBright, 0xff3d484d),
      (light.surfaceContainerLowest, 0xffffffff),
      (dark.surfaceContainerLowest, 0xff0b1317),
      (light.surfaceContainerLow, 0xfff2f6f7),
      (dark.surfaceContainerLow, 0xff172329),
      (light.surfaceContainerHigh, 0xffe5edef),
      (dark.surfaceContainerHigh, 0xff29383e),
      (light.surfaceContainerHighest, 0xffd5e3e6),
      (dark.surfaceContainerHighest, 0xff34454b),
      (_surfaceVariant(light), 0xffe5edef),
      (_surfaceVariant(dark), 0xff34454b),
      (light.outline, 0xff718588),
      (dark.outline, 0xff8fa2a7),
      (light.outlineVariant, 0xffbdcccc),
      (dark.outlineVariant, 0xff415159),
      (light.error, 0xffba1a1a),
      (dark.error, 0xffffb4ab),
      (light.onError, 0xffffffff),
      (dark.onError, 0xff690005),
      (light.errorContainer, 0xffffdad6),
      (dark.errorContainer, 0xff93000a),
      (light.onErrorContainer, 0xff410002),
      (dark.onErrorContainer, 0xffffdad6),
      (light.inverseSurface, 0xff29383e),
      (dark.inverseSurface, 0xffe1eef0),
      (light.onInverseSurface, 0xffecf3f4),
      (dark.onInverseSurface, 0xff26353a),
    ]) {
      expect(actual, Color(expected));
    }
    for (final scheme in [light, dark]) {
      expect(_background(scheme), scheme.surface);
      expect(_onBackground(scheme), scheme.onSurface);
      expect(scheme.scrim, Colors.black);
      expect(scheme.shadow, Colors.black);
    }
  });

  test('high contrast retains Material generated neutral and error roles', () {
    for (final (theme, contrastLevel) in [
      (SadaTheme.mediumContrastLight, 0.5),
      (SadaTheme.mediumContrastDark, 0.5),
      (SadaTheme.highContrastLight, 1.0),
      (SadaTheme.highContrastDark, 1.0),
    ]) {
      final scheme = theme.colorScheme;
      final generated = ColorScheme.fromSeed(
        seedColor: const Color(0xff005c66),
        brightness: theme.brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        contrastLevel: contrastLevel,
      );

      for (final (actual, expected) in [
        (_background(scheme), _background(generated)),
        (_onBackground(scheme), _onBackground(generated)),
        (_surfaceVariant(scheme), _surfaceVariant(generated)),
        (scheme.error, generated.error),
        (scheme.onError, generated.onError),
        (scheme.errorContainer, generated.errorContainer),
        (scheme.onErrorContainer, generated.onErrorContainer),
        (scheme.surfaceDim, generated.surfaceDim),
        (scheme.surfaceBright, generated.surfaceBright),
        (scheme.surfaceContainerLowest, generated.surfaceContainerLowest),
        (scheme.surfaceContainerLow, generated.surfaceContainerLow),
        (scheme.surfaceContainerHigh, generated.surfaceContainerHigh),
        (scheme.surfaceContainerHighest, generated.surfaceContainerHighest),
        (scheme.outline, generated.outline),
        (scheme.outlineVariant, generated.outlineVariant),
        (scheme.inverseSurface, generated.inverseSurface),
        (scheme.onInverseSurface, generated.onInverseSurface),
        (scheme.scrim, generated.scrim),
        (scheme.shadow, generated.shadow),
      ]) {
        expect(actual, expected);
      }
    }
  });

  test('positive and activity role pairs are readable in both appearances', () {
    for (final theme in [
      SadaTheme.light,
      SadaTheme.dark,
      SadaTheme.mediumContrastLight,
      SadaTheme.mediumContrastDark,
      SadaTheme.highContrastLight,
      SadaTheme.highContrastDark,
    ]) {
      final scheme = theme.colorScheme;
      for (final accent in SadaAccent.values) {
        final tone = accent.colors(scheme);
        expect(
          _contrast(tone.onContainer, tone.container),
          greaterThanOrEqualTo(4.5),
          reason: accent.name,
        );
        expect(
          _contrast(tone.ink, scheme.surfaceContainer),
          greaterThanOrEqualTo(4.5),
          reason: '${accent.name} on neutral cards',
        );
      }
      expect(
        theme.segmentedButtonTheme.style!.backgroundColor!.resolve({
          WidgetState.selected,
        }),
        scheme.primaryContainer,
      );
    }
    expect(
      SadaAccent.positive.colors(SadaTheme.light.colorScheme).ink,
      const Color(0xff176b43),
    );
    expect(
      SadaAccent.positive.colors(SadaTheme.dark.colorScheme).ink,
      const Color(0xff75d99f),
    );
  });

  testWidgets(
    'brand washes retain label contrast and are disabled at high contrast',
    (tester) async {
      for (final theme in [SadaTheme.light, SadaTheme.dark]) {
        for (final highContrast in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: MediaQuery(
                data: MediaQueryData(highContrast: highContrast),
                child: Builder(
                  builder: (context) {
                    for (final accent in [
                      SadaAccent.ocean,
                      SadaAccent.coral,
                      SadaAccent.lavender,
                      SadaAccent.featuredRoom,
                    ]) {
                      final wash = accent.wash(context);
                      if (highContrast) {
                        expect(wash, isNull);
                      } else {
                        final tone = accent.colors(context.colors);
                        for (final color in wash!.colors) {
                          expect(
                            _contrast(tone.onContainer, color),
                            greaterThanOrEqualTo(4.5),
                          );
                        }
                      }
                    }
                    final style = context.tonalActionStyle;
                    expect(
                      style.backgroundColor!.resolve({}),
                      context.colors.primaryContainer,
                    );
                    expect(
                      style.foregroundColor!.resolve({}),
                      context.colors.onPrimaryContainer,
                    );
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          );
        }
      }
    },
  );

  testWidgets('page content fits a narrow RTL layout with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.7)),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: PageBody(
                children: [
                  SectionHeading(
                    'مساحة لمحادثات اللغة مع أشخاص جدد',
                    subtitle: 'ابدأ محادثة في اللغة التي تريد ممارستها',
                  ),
                  Text(
                    'هذه تجربة نصية طويلة للتأكد من أن التخطيط يلتف بشكل سليم '
                    'على الشاشات الصغيرة وعند تكبير حجم النص.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('page content uses the documented width on wide windows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PageBody(
            children: [SizedBox(key: const Key('page-content'), height: 80)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byKey(const Key('page-content'))).width, 840);
    expect(tester.takeException(), isNull);
  });

  testWidgets('local motion respects Android remove animations', (
    tester,
  ) async {
    Duration? actual;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              actual = SadaMotion.duration(context, SadaMotion.standard);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(actual, Duration.zero);
  });

  testWidgets('local motion respects iOS Reduce Motion', (tester) async {
    Duration? actual;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(reduceMotion: true),
          child: Builder(
            builder: (context) {
              actual = SadaMotion.duration(context, SadaMotion.standard);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(actual, Duration.zero);
  });

  testWidgets('large-text layout checks use the actual text size', (
    tester,
  ) async {
    var normalText = true;
    var largeText = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1)),
              child: Builder(
                builder: (context) {
                  normalText = SadaLayout.stacksForLargeText(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: Builder(
                builder: (context) {
                  largeText = SadaLayout.stacksForLargeText(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );

    expect(normalText, isFalse);
    expect(largeText, isTrue);
  });
}

Color _surfaceVariant(ColorScheme scheme) {
  // ignore: deprecated_member_use
  return scheme.surfaceVariant;
}

Color _background(ColorScheme scheme) {
  // ignore: deprecated_member_use
  return scheme.background;
}

Color _onBackground(ColorScheme scheme) {
  // ignore: deprecated_member_use
  return scheme.onBackground;
}

double _contrast(Color foreground, Color background) {
  final first = _luminance(foreground);
  final second = _luminance(background);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

double _luminance(Color color) {
  double linearize(double value) {
    return value <= 0.04045
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(color.r) +
      0.7152 * linearize(color.g) +
      0.0722 * linearize(color.b);
}
