import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

void main() {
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
    }
  });

  test('signed-in typography separates headings, content and controls', () {
    for (final theme in [SadaTheme.light, SadaTheme.dark]) {
      final text = theme.textTheme;
      final buttons = theme.filledButtonTheme.style!;
      for (final (style, size, weight) in [
        (theme.appBarTheme.titleTextStyle, 24, FontWeight.w600),
        (text.titleLarge, 20, FontWeight.w600),
        (theme.dialogTheme.titleTextStyle, 20, FontWeight.w500),
        (text.roomTitle, 18, FontWeight.w500),
        (text.profileName, 18, FontWeight.w600),
        (text.titleMedium, 16, FontWeight.w500),
        (text.bodyLarge, 16, FontWeight.w400),
        (buttons.textStyle!.resolve({}), 14, FontWeight.w500),
        (
          theme.navigationBarTheme.labelTextStyle!.resolve({}),
          14,
          FontWeight.w500,
        ),
        (
          theme.navigationBarTheme.labelTextStyle!.resolve({
            WidgetState.selected,
          }),
          14,
          FontWeight.w500,
        ),
      ]) {
        expect(style?.fontSize, size);
        expect(style?.fontWeight, weight);
      }
      expect(buttons.minimumSize!.resolve({}), const Size(48, 48));
      expect(text.brandTitle?.fontWeight, FontWeight.w700);
      expect(text.displaySmall?.fontWeight, FontWeight.w700);
    }
  });

  test(
    'window modes use the available width rather than device categories',
    () {
      expect(SadaLayout.modeForWidth(599), SadaWindowMode.compact);
      expect(SadaLayout.modeForWidth(600), SadaWindowMode.medium);
      expect(SadaLayout.modeForWidth(839), SadaWindowMode.medium);
      expect(SadaLayout.modeForWidth(840), SadaWindowMode.expanded);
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
    for (final (theme, contrastLevel) in [
      (SadaTheme.light, 0.0),
      (SadaTheme.dark, 0.0),
      (SadaTheme.highContrastLight, 1.0),
      (SadaTheme.highContrastDark, 1.0),
    ]) {
      final scheme = theme.colorScheme;
      final generated = ColorScheme.fromSeed(
        seedColor: const Color(0xff006a70),
        brightness: theme.brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        contrastLevel: contrastLevel,
      );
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
        (
          'surface variant',
          scheme.onSurfaceVariant,
          _surfaceVariant(generated),
        ),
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

  test(
    'Ocean and Coral brand roles match the approved light and dark palette',
    () {
      final light = SadaTheme.light.colorScheme;
      final dark = SadaTheme.dark.colorScheme;

      expect(light.primary, const Color(0xff006a70));
      expect(light.onPrimary, const Color(0xffffffff));
      expect(light.primaryContainer, const Color(0xffb9eff0));
      expect(light.onPrimaryContainer, const Color(0xff00363a));
      expect(light.secondary, const Color(0xffa14c38));
      expect(light.onSecondary, const Color(0xffffffff));
      expect(light.secondaryContainer, const Color(0xffffdbd1));
      expect(light.onSecondaryContainer, const Color(0xff612719));
      expect(light.tertiary, const Color(0xff65558f));
      expect(light.onTertiary, const Color(0xffffffff));
      expect(light.tertiaryContainer, const Color(0xffe8ddff));
      expect(light.onTertiaryContainer, const Color(0xff34255c));
      expect(light.surface, const Color(0xfff5fafa));
      expect(light.surfaceContainer, const Color(0xffe7f0f0));
      expect(light.onSurface, const Color(0xff192324));
      expect(light.onSurfaceVariant, const Color(0xff465a5c));
      expect(light.inversePrimary, const Color(0xff78d5da));

      expect(dark.primary, const Color(0xff78d5da));
      expect(dark.onPrimary, const Color(0xff00363a));
      expect(dark.primaryContainer, const Color(0xff004f55));
      expect(dark.onPrimaryContainer, const Color(0xffb9eff0));
      expect(dark.secondary, const Color(0xffffb4a3));
      expect(dark.onSecondary, const Color(0xff5b2117));
      expect(dark.secondaryContainer, const Color(0xff76382a));
      expect(dark.onSecondaryContainer, const Color(0xffffdbd1));
      expect(dark.tertiary, const Color(0xffcdbdfa));
      expect(dark.onTertiary, const Color(0xff34255c));
      expect(dark.tertiaryContainer, const Color(0xff4d3d74));
      expect(dark.onTertiaryContainer, const Color(0xffe8ddff));
      expect(dark.surface, const Color(0xff101819));
      expect(dark.surfaceContainer, const Color(0xff202c2d));
      expect(dark.onSurface, const Color(0xffe1ebea));
      expect(dark.onSurfaceVariant, const Color(0xffbacbcd));
      expect(dark.inversePrimary, const Color(0xff006a70));

      for (final scheme in [light, dark]) {
        expect(scheme.primaryFixed, const Color(0xffb9eff0));
        expect(scheme.primaryFixedDim, const Color(0xff78d5da));
        expect(scheme.onPrimaryFixed, const Color(0xff00363a));
        expect(scheme.onPrimaryFixedVariant, const Color(0xff004f55));
        expect(scheme.secondaryFixed, const Color(0xffffdbd1));
        expect(scheme.secondaryFixedDim, const Color(0xffffb4a3));
        expect(scheme.onSecondaryFixed, const Color(0xff5b2117));
        expect(scheme.onSecondaryFixedVariant, const Color(0xff76382a));
        expect(scheme.tertiaryFixed, const Color(0xffe8ddff));
        expect(scheme.tertiaryFixedDim, const Color(0xffcdbdfa));
        expect(scheme.onTertiaryFixed, const Color(0xff34255c));
        expect(scheme.onTertiaryFixedVariant, const Color(0xff4d3d74));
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
    },
  );

  test('supporting roles retain Flutter generated fidelity colors', () {
    for (final (theme, contrastLevel) in [
      (SadaTheme.light, 0.0),
      (SadaTheme.dark, 0.0),
      (SadaTheme.highContrastLight, 1.0),
      (SadaTheme.highContrastDark, 1.0),
    ]) {
      final scheme = theme.colorScheme;
      final generated = ColorScheme.fromSeed(
        seedColor: const Color(0xff006a70),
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
