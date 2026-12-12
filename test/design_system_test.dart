import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

void main() {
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

  test('semantic text and control colors meet contrast targets', () {
    for (final theme in [
      SadaTheme.light,
      SadaTheme.dark,
      SadaTheme.highContrastLight,
      SadaTheme.highContrastDark,
    ]) {
      final scheme = theme.colorScheme;
      for (final (foreground, background) in [
        (scheme.onPrimary, scheme.primary),
        (scheme.onPrimaryContainer, scheme.primaryContainer),
        (scheme.onSecondary, scheme.secondary),
        (scheme.onSecondaryContainer, scheme.secondaryContainer),
        (scheme.onTertiary, scheme.tertiary),
        (scheme.onTertiaryContainer, scheme.tertiaryContainer),
        (scheme.onError, scheme.error),
        (scheme.onErrorContainer, scheme.errorContainer),
        (scheme.onSurface, scheme.surface),
        (scheme.onSurfaceVariant, scheme.surfaceContainerHighest),
        (scheme.onInverseSurface, scheme.inverseSurface),
      ]) {
        expect(_contrast(foreground, background), greaterThanOrEqualTo(4.5));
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

  testWidgets('local motion respects the reduced-motion preference', (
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
