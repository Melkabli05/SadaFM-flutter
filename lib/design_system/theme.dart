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
  static const large = 1200.0;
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

  /// Shared mobile gutters, with more writing space on very narrow phones.
  static double pageInset(double width) {
    final gutter = width < SadaBreakpoints.extraCompact
        ? Space.sm
        : width < SadaBreakpoints.medium
        ? Space.md
        : Space.lg;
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
  TextStyle? get pageTitle => titleLarge?.copyWith(fontWeight: FontWeight.w600);

  TextStyle? get sectionTitle =>
      titleMedium?.copyWith(fontWeight: FontWeight.w600);

  TextStyle? get sheetTitle => sectionTitle;

  TextStyle? get dialogTitle => sectionTitle;

  // Keep the room chrome compact without reducing reading text or input.
  TextStyle? get roomTitle => titleMedium;

  TextStyle? get roomSectionTitle =>
      titleSmall?.copyWith(fontWeight: FontWeight.w600);

  TextStyle? get roomSheetTitle => sheetTitle;

  TextStyle? get roomPersonName => labelMedium;

  TextStyle? get roomActivityPrompt => bodyMediumEmphasized;

  TextStyle? get profileName => sectionTitle;

  TextStyle? get brandTitle =>
      titleLarge?.copyWith(fontWeight: FontWeight.w700);

  TextStyle? get onboardingHeadline =>
      headlineSmall?.copyWith(fontWeight: FontWeight.w600);
}

/// Preserve Material's script-specific geometry (including both baseline and
/// emphasized roles). On iOS, map the everyday reading and title roles to
/// Apple's default Dynamic Type sizes and leading; editorial display styles
/// remain available for the welcome screen. System TextScaler is independent.
TextTheme _iosTextGeometry(TextTheme source) {
  TextStyle? role(TextStyle? style, double size, double line) =>
      style?.copyWith(fontSize: size, height: line / size, letterSpacing: 0);

  return source.copyWith(
    headlineLarge: role(source.headlineLarge, 34, 41),
    headlineLargeEmphasized: role(source.headlineLargeEmphasized, 34, 41),
    headlineMedium: role(source.headlineMedium, 28, 34),
    headlineMediumEmphasized: role(source.headlineMediumEmphasized, 28, 34),
    headlineSmall: role(source.headlineSmall, 22, 28),
    headlineSmallEmphasized: role(source.headlineSmallEmphasized, 22, 28),
    titleLarge: role(source.titleLarge, 22, 28),
    titleLargeEmphasized: role(source.titleLargeEmphasized, 22, 28),
    titleMedium: role(source.titleMedium, 17, 22),
    titleMediumEmphasized: role(source.titleMediumEmphasized, 17, 22),
    titleSmall: role(source.titleSmall, 15, 20),
    titleSmallEmphasized: role(source.titleSmallEmphasized, 15, 20),
    bodyLarge: role(source.bodyLarge, 17, 22),
    bodyLargeEmphasized: role(source.bodyLargeEmphasized, 17, 22),
    bodyMedium: role(source.bodyMedium, 15, 20),
    bodyMediumEmphasized: role(source.bodyMediumEmphasized, 15, 20),
    bodySmall: role(source.bodySmall, 13, 18),
    bodySmallEmphasized: role(source.bodySmallEmphasized, 13, 18),
    labelLarge: role(source.labelLarge, 15, 20),
    labelLargeEmphasized: role(source.labelLargeEmphasized, 15, 20),
    labelMedium: role(source.labelMedium, 12, 16),
    labelMediumEmphasized: role(source.labelMediumEmphasized, 12, 16),
    labelSmall: role(source.labelSmall, 11, 13),
    labelSmallEmphasized: role(source.labelSmallEmphasized, 11, 13),
  );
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
        ink: Color(dark ? 0xff8cceff : 0xff2568a1),
        container: Color(dark ? 0xff173a56 : 0xffd9f2fb),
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
        ink: scheme.secondary,
        container: scheme.secondaryContainer,
        onContainer: scheme.onSecondaryContainer,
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
          Color.lerp(tone.container, SadaEnergy.sky, dark ? .18 : .50)!,
        ],
      );
    }
    final neighbor = switch (this) {
      ocean => SadaEnergy.sky,
      coral => SadaEnergy.rose,
      lavender => SadaEnergy.periwinkle,
      featuredRoom => SadaEnergy.rose,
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

/// Brighter neighbors and hand-picked overlap hues. Use the overlap only
/// for a specific state: not as a text color or a general Material role.
abstract final class SadaEnergy {
  static const sky = Color(0xff8cceff);
  static const rose = Color(0xffffb7cf);
  static const periwinkle = Color(0xffc3cbff);
  static const electricAqua = Color(0xff3de6ee);
  static const guava = Color(0xffff7898);
  static const lilac = Color(0xffa38aff);

  static Color speaking(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (MediaQuery.highContrastOf(context)) return scheme.primary;
    // A raw bright cyan would disappear against a light stage surface.
    return scheme.brightness == Brightness.dark
        ? electricAqua
        : Color.lerp(scheme.primary, electricAqua, .22)!;
  }
}

enum SadaContrast { standard, medium, high }

abstract final class SadaTheme {
  // Native behavior depends on platform. Cache per platform instead of
  // freezing the first theme (e.g. Android) for every subsequent UI fixture.
  static final _themes =
      <(TargetPlatform, Brightness, SadaContrast), ThemeData>{};

  static ThemeData _theme(
    Brightness brightness, [
    SadaContrast contrast = SadaContrast.standard,
  ]) {
    final platform = defaultTargetPlatform;
    return _themes.putIfAbsent((
      platform,
      brightness,
      contrast,
    ), () => build(brightness, contrast: contrast, platform: platform));
  }

  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);
  static ThemeData get mediumContrastLight =>
      _theme(Brightness.light, SadaContrast.medium);
  static ThemeData get mediumContrastDark =>
      _theme(Brightness.dark, SadaContrast.medium);
  static ThemeData get highContrastLight =>
      _theme(Brightness.light, SadaContrast.high);
  static ThemeData get highContrastDark =>
      _theme(Brightness.dark, SadaContrast.high);

  static ThemeData build(
    Brightness brightness, {
    bool highContrast = false,
    SadaContrast contrast = SadaContrast.standard,
    TargetPlatform? platform,
  }) {
    final target = platform ?? defaultTargetPlatform;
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
    final generatedScheme = fromSeed(const Color(0xff005c66));
    // Keep the shared SadaFM palette at standard contrast. At elevated contrast,
    // derive paired roles from each brand seed rather than changing ink alone.
    final scheme = generatedScheme.copyWith(
      primary: Color(dark ? 0xff9aeaf5 : 0xff005c66),
      onPrimary: Color(dark ? 0xff00363e : 0xffffffff),
      primaryContainer: Color(dark ? 0xff16434b : 0xffd3f4f6),
      onPrimaryContainer: Color(dark ? 0xffc0f1f6 : 0xff004850),
      secondary: Color(dark ? 0xffffb49f : 0xffb54e3e),
      onSecondary: Color(dark ? 0xff511e16 : 0xffffffff),
      secondaryContainer: Color(dark ? 0xff66382e : 0xffffe1d9),
      onSecondaryContainer: Color(dark ? 0xffffd9ce : 0xff84342b),
      tertiary: Color(dark ? 0xffd1bfff : 0xff65549b),
      onTertiary: Color(dark ? 0xff372054 : 0xffffffff),
      tertiaryContainer: Color(dark ? 0xff413563 : 0xffeeeaff),
      onTertiaryContainer: Color(dark ? 0xfff1e8ff : 0xff4f387c),
      surfaceTint: Color(dark ? 0xff9aeaf5 : 0xff005c66),
      inversePrimary: Color(dark ? 0xff005c66 : 0xff9aeaf5),
      primaryFixed: const Color(0xffd3f4f6),
      primaryFixedDim: const Color(0xff9aeaf5),
      onPrimaryFixed: const Color(0xff00363e),
      onPrimaryFixedVariant: const Color(0xff16434b),
      secondaryFixed: const Color(0xffffe1d9),
      secondaryFixedDim: const Color(0xffffb49f),
      onSecondaryFixed: const Color(0xff84342b),
      onSecondaryFixedVariant: const Color(0xff66382e),
      tertiaryFixed: const Color(0xffeeeaff),
      tertiaryFixedDim: const Color(0xffd1bfff),
      onTertiaryFixed: const Color(0xff372054),
      onTertiaryFixedVariant: const Color(0xff413563),
    );
    final coral = level > 0 ? fromSeed(const Color(0xffb54e3e)) : null;
    final lavender = level > 0 ? fromSeed(const Color(0xff65549b)) : null;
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
            surface: Color(dark ? 0xff10191c : 0xfff7fafa),
            onSurface: Color(dark ? 0xffe1eef0 : 0xff142324),
            surfaceDim: Color(dark ? 0xff10191c : 0xffe0e9ea),
            surfaceBright: Color(dark ? 0xff3d484d : 0xffffffff),
            surfaceContainerLowest: Color(dark ? 0xff0b1317 : 0xffffffff),
            surfaceContainerLow: Color(dark ? 0xff172329 : 0xfff2f6f7),
            surfaceContainer: Color(dark ? 0xff202d32 : 0xffeff4f4),
            surfaceContainerHigh: Color(dark ? 0xff29383e : 0xffe5edef),
            surfaceContainerHighest: Color(dark ? 0xff34454b : 0xffd5e3e6),
            onSurfaceVariant: Color(dark ? 0xffadc3c8 : 0xff42585c),
            outline: Color(dark ? 0xff8fa2a7 : 0xff718588),
            outlineVariant: Color(dark ? 0xff415159 : 0xffbdcccc),
            error: Color(dark ? 0xffffb4ab : 0xffba1a1a),
            onError: Color(dark ? 0xff690005 : 0xffffffff),
            errorContainer: Color(dark ? 0xff93000a : 0xffffdad6),
            onErrorContainer: Color(dark ? 0xffffdad6 : 0xff410002),
            inverseSurface: Color(dark ? 0xffe1eef0 : 0xff29383e),
            onInverseSurface: Color(dark ? 0xff26353a : 0xffecf3f4),
            // Keep the deprecated compatibility roles coherent as well.
            // ignore: deprecated_member_use
            background: Color(dark ? 0xff10191c : 0xfff7fafa),
            // ignore: deprecated_member_use
            onBackground: Color(dark ? 0xffe1eef0 : 0xff142324),
            // ignore: deprecated_member_use
            surfaceVariant: Color(dark ? 0xff34454b : 0xffe5edef),
          );
    final typography = Typography.material2025(
      platform: target,
      colorScheme: effectiveScheme,
      englishLike: target == TargetPlatform.iOS
          ? _iosTextGeometry(Typography.englishLike2025)
          : null,
      dense: target == TargetPlatform.iOS
          ? _iosTextGeometry(Typography.dense2025)
          : null,
      tall: target == TargetPlatform.iOS
          ? _iosTextGeometry(Typography.tall2025)
          : null,
    );
    final base = ThemeData(
      useMaterial3: true,
      platform: target,
      colorScheme: effectiveScheme,
      typography: typography,
    );
    // Theme.of localizes text geometry using the current script category.
    // Component defaults below need concrete metrics before localization.
    final text = typography.englishLike.merge(base.textTheme);
    final accessibleButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16),
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: effectiveScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: effectiveScheme.surface,
        foregroundColor: effectiveScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: Space.xxxxl + Space.sm,
        titleTextStyle: text.pageTitle,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: effectiveScheme.surfaceContainer,
        indicatorColor: effectiveScheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: Space.xxxxl + Space.lg,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? effectiveScheme.onPrimaryContainer
                : effectiveScheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: effectiveScheme.surfaceContainer,
        indicatorColor: effectiveScheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        labelType: NavigationRailLabelType.all,
        selectedLabelTextStyle: text.labelMedium,
        unselectedLabelTextStyle: text.labelMedium,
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
        constraints: const BoxConstraints(minHeight: Space.xxxxl),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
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
          EdgeInsetsDirectional.fromSTEB(Space.lg, 0, Space.md, 0),
        ),
        constraints: const BoxConstraints(minHeight: Space.xxxxl + Space.sm),
        textStyle: WidgetStatePropertyAll(text.bodyMedium),
        hintStyle: WidgetStatePropertyAll(
          text.bodyMedium?.copyWith(color: effectiveScheme.onSurfaceVariant),
        ),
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
        minTileHeight: Space.xxxxl + Space.sm,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.md),
        horizontalTitleGap: Space.md,
        minLeadingWidth: Space.xxl,
        titleTextStyle: text.bodyMedium,
        subtitleTextStyle: text.bodySmall,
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
