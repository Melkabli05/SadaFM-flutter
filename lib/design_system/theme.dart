import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

abstract final class Space {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const compact = 6.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 40.0;
  static const xxxxl = 48.0;
  static const page = 20.0;
}

abstract final class SadaBreakpoints {
  static const extraCompact = 360.0;
  static const medium = 600.0;
  static const navigationRail = 700.0;
  static const expanded = 840.0;
  static const modalMaxWidth = 560.0;
  static const discoveryGrid = medium;
  static const contentMaxWidth = expanded;
}

enum SadaWindowMode { compact, medium, expanded }

abstract final class SadaLayout {
  static SadaWindowMode modeForWidth(double width) => switch (width) {
    < SadaBreakpoints.medium => SadaWindowMode.compact,
    < SadaBreakpoints.expanded => SadaWindowMode.medium,
    _ => SadaWindowMode.expanded,
  };

  static SadaWindowMode windowMode(BuildContext context) =>
      modeForWidth(MediaQuery.sizeOf(context).width);

  /// Web mobile uses 12 px side gutters. Keep the same optical density in
  /// Flutter while centering content on expanded native windows.
  static double pageInset(double width) {
    final gutter = width < SadaBreakpoints.medium ? Space.md : Space.lg;
    return width > SadaBreakpoints.contentMaxWidth + 2 * gutter
        ? (width - SadaBreakpoints.contentMaxWidth) / 2
        : gutter;
  }

  static bool stacksForLargeText(BuildContext context, {double at = 24}) {
    final scaler = MediaQuery.textScalerOf(context);
    return scaler.scale(at) / at >= 1.3;
  }
}

abstract final class SadaRadii {
  static const indicator = 2.0;
  static const extraSmall = 4.0;
  static const joinedBubble = 6.0;
  static const small = 8.0;
  static const medium = 12.0;
  static const commentBubble = 14.0;
  static const large = 16.0;
  static const textField = 20.0;
  static const messageBubble = 20.0;
  static const surface = 24.0;
  static const extraLarge = 28.0;
  static const extraExtraLarge = 32.0;
}

abstract final class SadaShapes {
  static const pill = StadiumBorder();
  static const extraSmall = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.extraSmall)),
  );
  static const small = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.small)),
  );
  static const medium = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.medium)),
  );
  static const large = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.large)),
  );
  static const extraLarge = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.extraLarge)),
  );
  static const extraExtraLarge = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.extraExtraLarge)),
  );
  static const surface = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SadaRadii.surface)),
  );

  /// Connected action groups have soft seams and pill-like outer edges.
  static const actionGroupStart = RoundedRectangleBorder(
    borderRadius: BorderRadiusDirectional.horizontal(
      start: Radius.circular(SadaRadii.extraLarge),
      end: Radius.circular(SadaRadii.small),
    ),
  );
  static const actionGroupEnd = RoundedRectangleBorder(
    borderRadius: BorderRadiusDirectional.horizontal(
      start: Radius.circular(SadaRadii.small),
      end: Radius.circular(SadaRadii.extraLarge),
    ),
  );

  /// Vertical pairs keep a tight seam and softer outside edges.
  static const connectedTop = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(SadaRadii.extraLarge),
      bottom: Radius.circular(SadaRadii.small),
    ),
  );
  static const connectedBottom = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(SadaRadii.small),
      bottom: Radius.circular(SadaRadii.extraLarge),
    ),
  );
  static const expressiveSurface = RoundedRectangleBorder(
    borderRadius: BorderRadiusDirectional.only(
      topStart: Radius.circular(SadaRadii.extraExtraLarge),
      topEnd: Radius.circular(SadaRadii.large),
      bottomStart: Radius.circular(SadaRadii.large),
      bottomEnd: Radius.circular(SadaRadii.extraExtraLarge),
    ),
  );
  static const sheet = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(SadaRadii.extraExtraLarge),
    ),
  );
  static WidgetStateProperty<OutlinedBorder> press(
    BuildContext context, {
    OutlinedBorder rest = pill,
    OutlinedBorder pressed = medium,
  }) {
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    return WidgetStateProperty.resolveWith(
      (states) => !reduceMotion && states.contains(WidgetState.pressed)
          ? pressed
          : rest,
    );
  }

  static final badge = MaterialShapeBorder(shape: MaterialShapes.gem);
  static final voiceGlyph = MaterialShapeBorder(shape: MaterialShapes.fan);
}

abstract final class SadaMotion {
  static const instant = Duration.zero;
  static const fast = Duration(milliseconds: 100);
  static const standard = Duration(milliseconds: 200);
  static const emphasized = Duration(milliseconds: 300);
  static const extended = Duration(milliseconds: 450);

  static bool shouldReduceMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.reduceMotionOf(context);

  static Duration duration(BuildContext context, Duration duration) =>
      shouldReduceMotion(context) ? Duration.zero : duration;

  static AnimationStyle controlSheet(BuildContext context) =>
      shouldReduceMotion(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: emphasized,
          reverseDuration: standard,
          curve: spatialCurve,
          reverseCurve: Curves.easeInCubic,
        );

  static const spatialCurve = Curves.easeOutCubic;
  static const effectsCurve = Curves.easeInOutCubic;
}

/// Content roles that are more specific than Material's general-purpose titles.
extension SadaTypography on TextTheme {
  TextStyle? get dialogTitle =>
      titleLarge?.copyWith(fontWeight: FontWeight.w500);

  TextStyle? get roomTitle => titleMedium?.copyWith(fontSize: 18, height: 1.35);

  TextStyle? get profileName =>
      roomTitle?.copyWith(fontWeight: FontWeight.w600, height: 1.3);

  TextStyle? get brandTitle =>
      titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700);

  TextStyle? get onboardingHeadline =>
      headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.33);
}

/// Semantic accent colors shared by live state, event badges and activities.
/// Selection always uses Material primaryContainer, never a decorative accent.
enum SadaAccent {
  ocean,
  dailyBlue,
  coral,
  lavender,
  positive,
  rose,
  periwinkle,
  amber,
  featuredRoom;

  ({Color ink, Color container, Color onContainer}) colors(ColorScheme scheme) {
    final dark = scheme.brightness == Brightness.dark;
    return switch (this) {
      ocean => (
        ink: scheme.primary,
        container: scheme.primaryContainer,
        onContainer: scheme.onPrimaryContainer,
      ),
      dailyBlue => (
        ink: Color(dark ? 0xff92ccf8 : 0xff2568a1),
        container: Color(dark ? 0xff173a56 : 0xffcee7ff),
        onContainer: Color(dark ? 0xffd5edff : 0xff143955),
      ),
      coral => (
        ink: scheme.secondary,
        container: scheme.secondaryContainer,
        onContainer: scheme.onSecondaryContainer,
      ),
      lavender => (
        ink: scheme.tertiary,
        container: scheme.tertiaryContainer,
        onContainer: scheme.onTertiaryContainer,
      ),
      positive => (
        ink: Color(dark ? 0xff75d99f : 0xff176b43),
        container: Color(dark ? 0xff163d2d : 0xffd5f3e2),
        onContainer: Color(dark ? 0xffbcebca : 0xff124a31),
      ),
      rose => (
        ink: Color(dark ? 0xfff8b3d0 : 0xff934264),
        container: Color(dark ? 0xff68304a : 0xffffdae8),
        onContainer: Color(dark ? 0xffffdae8 : 0xff42192d),
      ),
      periwinkle => (
        ink: Color(dark ? 0xffbac6ff : 0xff485ba3),
        container: Color(dark ? 0xff344682 : 0xffdee4ff),
        onContainer: Color(dark ? 0xffdee4ff : 0xff17285f),
      ),
      amber => (
        ink: Color(dark ? 0xfffbc566 : 0xff795400),
        container: Color(dark ? 0xff5b4000 : 0xffffe1a5),
        onContainer: Color(dark ? 0xffffe1a5 : 0xff3a2a00),
      ),
      featuredRoom => (
        // Slightly deeper light ink for contrast on compact native surfaces.
        ink: Color(dark ? 0xffffb784 : 0xff984411),
        container: Color(dark ? 0xff62351e : 0xffffd5b3),
        onContainer: Color(dark ? 0xffffdbc4 : 0xff562607),
      ),
    };
  }

  /// A restrained, background-only hue shift. The solid container remains
  /// the fallback for high contrast and the original on-container ink stays.
  LinearGradient? wash(BuildContext context) {
    if (MediaQuery.highContrastOf(context)) return null;
    final scheme = Theme.of(context).colorScheme;
    if (this == dailyBlue) {
      final tone = colors(scheme);
      final dark = scheme.brightness == Brightness.dark;
      return LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [
          Color.lerp(tone.container, scheme.surface, dark ? .18 : .28)!,
          Color.lerp(tone.container, tone.ink, dark ? .16 : .22)!,
          Color.lerp(
            tone.container,
            const Color(0xff90d8ff),
            dark ? .18 : .50,
          )!,
        ],
      );
    }
    final neighbor = switch (this) {
      ocean => const Color(0xff7ad9f1),
      coral => const Color(0xfff6a5b1),
      lavender => const Color(0xffb4b9fa),
      featuredRoom => const Color(0xffffd17d),
      _ => null,
    };
    if (neighbor == null) return null;
    final container = colors(scheme).container;
    return LinearGradient(
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
      colors: [container, Color.lerp(container, neighbor, 0.20)!],
    );
  }
}

enum SadaContrast { standard, medium, high }

abstract final class SadaTheme {
  static final light = build(Brightness.light);
  static final dark = build(Brightness.dark);
  static final mediumContrastLight = build(
    Brightness.light,
    contrast: SadaContrast.medium,
  );
  static final mediumContrastDark = build(
    Brightness.dark,
    contrast: SadaContrast.medium,
  );
  static final highContrastLight = build(Brightness.light, highContrast: true);
  static final highContrastDark = build(Brightness.dark, highContrast: true);

  static ThemeData build(
    Brightness brightness, {
    bool highContrast = false,
    SadaContrast contrast = SadaContrast.standard,
  }) {
    final dark = brightness == Brightness.dark;
    final level = highContrast
        ? 1.0
        : switch (contrast) {
            SadaContrast.standard => 0.0,
            SadaContrast.medium => 0.5,
            SadaContrast.high => 1.0,
          };
    ColorScheme fromSeed(Color seed) => ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      contrastLevel: level,
    );
    final generatedScheme = fromSeed(const Color(0xff006a70));
    // Keep the approved web palette at standard contrast. At elevated contrast,
    // derive paired roles from each brand seed rather than changing ink alone.
    final scheme = generatedScheme.copyWith(
      primary: Color(dark ? 0xff78d5da : 0xff006a70),
      onPrimary: Color(dark ? 0xff00363a : 0xffffffff),
      primaryContainer: Color(dark ? 0xff004f55 : 0xffb9eff0),
      onPrimaryContainer: Color(dark ? 0xffb9eff0 : 0xff00363a),
      secondary: Color(dark ? 0xffffb4a3 : 0xffa14c38),
      onSecondary: Color(dark ? 0xff5b2117 : 0xffffffff),
      secondaryContainer: Color(dark ? 0xff76382a : 0xffffdbd1),
      onSecondaryContainer: Color(dark ? 0xffffdbd1 : 0xff612719),
      tertiary: Color(dark ? 0xffcdbdfa : 0xff65558f),
      onTertiary: Color(dark ? 0xff34255c : 0xffffffff),
      tertiaryContainer: Color(dark ? 0xff4d3d74 : 0xffe8ddff),
      onTertiaryContainer: Color(dark ? 0xffe8ddff : 0xff34255c),
      surfaceTint: Color(dark ? 0xff78d5da : 0xff006a70),
      inversePrimary: Color(dark ? 0xff006a70 : 0xff78d5da),
      primaryFixed: const Color(0xffb9eff0),
      primaryFixedDim: const Color(0xff78d5da),
      onPrimaryFixed: const Color(0xff00363a),
      onPrimaryFixedVariant: const Color(0xff004f55),
      secondaryFixed: const Color(0xffffdbd1),
      secondaryFixedDim: const Color(0xffffb4a3),
      onSecondaryFixed: const Color(0xff612719),
      onSecondaryFixedVariant: const Color(0xff76382a),
      tertiaryFixed: const Color(0xffe8ddff),
      tertiaryFixedDim: const Color(0xffcdbdfa),
      onTertiaryFixed: const Color(0xff34255c),
      onTertiaryFixedVariant: const Color(0xff4d3d74),
    );
    final coral = level > 0 ? fromSeed(const Color(0xffa14c38)) : null;
    final lavender = level > 0 ? fromSeed(const Color(0xff65558f)) : null;
    final effectiveScheme = level > 0
        ? generatedScheme.copyWith(
            // Distinguish selected surfaces from filled actions even in the
            // elevated-contrast schemes. Generated accent/container tones can
            // converge; retain the approved brand containers and use the
            // contrast-adjusted surface foreground against them.
            primaryContainer: scheme.primaryContainer,
            onPrimaryContainer: generatedScheme.onSurface,
            secondary: coral!.primary,
            onSecondary: coral.onPrimary,
            secondaryContainer: scheme.secondaryContainer,
            onSecondaryContainer: generatedScheme.onSurface,
            secondaryFixed: coral.primaryFixed,
            secondaryFixedDim: coral.primaryFixedDim,
            onSecondaryFixed: coral.onPrimaryFixed,
            onSecondaryFixedVariant: coral.onPrimaryFixedVariant,
            tertiary: lavender!.primary,
            onTertiary: lavender.onPrimary,
            tertiaryContainer: scheme.tertiaryContainer,
            onTertiaryContainer: generatedScheme.onSurface,
            tertiaryFixed: lavender.primaryFixed,
            tertiaryFixedDim: lavender.primaryFixedDim,
            onTertiaryFixed: lavender.onPrimaryFixed,
            onTertiaryFixedVariant: lavender.onPrimaryFixedVariant,
          )
        : scheme.copyWith(
            surface: Color(dark ? 0xff101819 : 0xfff5fafa),
            onSurface: Color(dark ? 0xffe1ebea : 0xff192324),
            surfaceDim: Color(dark ? 0xff101819 : 0xffdde7e7),
            surfaceBright: Color(dark ? 0xff3a4546 : 0xffffffff),
            surfaceContainerLowest: Color(dark ? 0xff0b1314 : 0xffffffff),
            surfaceContainerLow: Color(dark ? 0xff162122 : 0xffeff5f5),
            surfaceContainer: Color(dark ? 0xff202c2d : 0xffe7f0f0),
            surfaceContainerHigh: Color(dark ? 0xff293637 : 0xffdee8e9),
            surfaceContainerHighest: Color(dark ? 0xff344243 : 0xffd5e1e2),
            onSurfaceVariant: Color(dark ? 0xffbacbcd : 0xff465a5c),
            outline: Color(dark ? 0xff8b9d9f : 0xff758688),
            outlineVariant: Color(dark ? 0xff405254 : 0xffbccbcc),
            error: Color(dark ? 0xffffb4ab : 0xffba1a1a),
            onError: Color(dark ? 0xff690005 : 0xffffffff),
            errorContainer: Color(dark ? 0xff93000a : 0xffffdad6),
            onErrorContainer: Color(dark ? 0xffffdad6 : 0xff410002),
            inverseSurface: Color(dark ? 0xffe1ebea : 0xff293637),
            onInverseSurface: Color(dark ? 0xff263233 : 0xffecf3f3),
            // Keep the deprecated compatibility roles coherent as well.
            // ignore: deprecated_member_use
            background: Color(dark ? 0xff101819 : 0xfff5fafa),
            // ignore: deprecated_member_use
            onBackground: Color(dark ? 0xffe1ebea : 0xff192324),
            // ignore: deprecated_member_use
            surfaceVariant: Color(dark ? 0xff344243 : 0xffdee8e9),
          );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: effectiveScheme,
      typography: Typography.material2025(
        platform: defaultTargetPlatform,
        colorScheme: effectiveScheme,
      ),
    );
    final text = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -1.1,
        height: 1.04,
      ),
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.75,
        height: 1.08,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.55,
        height: 1.1,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 1.25,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.4,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.4,
      ),
      bodyLarge: (base.textTheme.bodyLarge ?? const TextStyle()).copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      bodyMedium: (base.textTheme.bodyMedium ?? const TextStyle()).copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
    );
    final accessibleButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16),
      ),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
    );

    return base.copyWith(
      scaffoldBackgroundColor: effectiveScheme.surface,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: effectiveScheme.surface,
        foregroundColor: effectiveScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 64,
        titleTextStyle: text.headlineSmall,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: effectiveScheme.surfaceContainer,
        indicatorColor: effectiveScheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 84,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? effectiveScheme.onPrimaryContainer
                : effectiveScheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: effectiveScheme.surfaceContainer,
        indicatorColor: effectiveScheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        labelType: NavigationRailLabelType.all,
        selectedLabelTextStyle: text.labelLarge,
        unselectedLabelTextStyle: text.labelLarge,
      ),
      cardTheme: CardThemeData(
        color: effectiveScheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: SadaShapes.surface,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: effectiveScheme.surfaceContainerLow,
        showDragHandle: true,
        shape: SadaShapes.sheet,
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: text.dialogTitle,
        backgroundColor: effectiveScheme.surfaceContainerLow,
        shape: SadaShapes.surface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: effectiveScheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SadaRadii.textField),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SadaRadii.textField),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SadaRadii.textField),
          borderSide: BorderSide(color: effectiveScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SadaRadii.textField),
          borderSide: BorderSide(color: effectiveScheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SadaRadii.textField),
          borderSide: BorderSide(color: effectiveScheme.error, width: 2),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(
          effectiveScheme.surfaceContainerHigh,
        ),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: const WidgetStatePropertyAll(SadaShapes.pill),
        padding: const WidgetStatePropertyAll(
          EdgeInsetsDirectional.fromSTEB(20, 0, 12, 0),
        ),
        constraints: const BoxConstraints(minHeight: 56),
      ),
      filledButtonTheme: FilledButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: accessibleButton,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: accessibleButton.copyWith(
          side: WidgetStatePropertyAll(
            BorderSide(color: effectiveScheme.outline),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: accessibleButton,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: accessibleButton,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: SadaShapes.pill,
        side: BorderSide.none,
        backgroundColor: effectiveScheme.surfaceContainerHigh,
        selectedColor: effectiveScheme.primaryContainer,
        checkmarkColor: effectiveScheme.onPrimaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: effectiveScheme.onSurface),
        secondaryLabelStyle: text.labelLarge?.copyWith(
          color: effectiveScheme.onPrimaryContainer,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return null;
            return states.contains(WidgetState.selected)
                ? effectiveScheme.primaryContainer
                : effectiveScheme.surfaceContainer;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return null;
            return states.contains(WidgetState.selected)
                ? effectiveScheme.onPrimaryContainer
                : effectiveScheme.onSurface;
          }),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        minTileHeight: 64,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
        horizontalTitleGap: Space.lg,
        minLeadingWidth: 40,
        shape: SadaShapes.surface,
      ),
      iconButtonTheme: IconButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        variant: StyleVariant.material3Expressive,
        backgroundColor: effectiveScheme.primary,
        foregroundColor: effectiveScheme.onPrimary,
        extendedTextStyle: text.labelLarge,
        extendedPadding: const EdgeInsets.symmetric(horizontal: Space.xl),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: effectiveScheme.primary,
        linearTrackColor: effectiveScheme.surfaceContainerHigh,
        linearMinHeight: 4,
        borderRadius: BorderRadius.circular(SadaRadii.small),
        strokeCap: StrokeCap.round,
      ),
      dividerTheme: DividerThemeData(
        color: effectiveScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: effectiveScheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: effectiveScheme.onInverseSurface,
        ),
        shape: SadaShapes.surface,
      ),
    );
  }
}
