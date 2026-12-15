import 'package:material_ui/material_ui.dart';

abstract final class Space {
  static const xs = 4.0;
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

  static bool stacksForLargeText(BuildContext context, {double at = 24}) {
    final scaler = MediaQuery.textScalerOf(context);
    return scaler.scale(at) / at >= 1.3;
  }
}

abstract final class SadaShapes {
  static const pill = StadiumBorder();
  static const extraSmall = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
  );
  static const small = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );
  static const medium = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  static const large = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
  );
  static const extraLarge = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(28)),
  );
  static const extraExtraLarge = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(32)),
  );
  static const surface = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(24)),
  );
  static const expressiveSurface = RoundedRectangleBorder(
    borderRadius: BorderRadiusDirectional.only(
      topStart: Radius.circular(32),
      topEnd: Radius.circular(16),
      bottomStart: Radius.circular(16),
      bottomEnd: Radius.circular(32),
    ),
  );
  static const sheet = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
  );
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

abstract final class SadaTheme {
  static final light = build(Brightness.light);
  static final dark = build(Brightness.dark);
  static final highContrastLight = build(Brightness.light, highContrast: true);
  static final highContrastDark = build(Brightness.dark, highContrast: true);

  static ThemeData build(Brightness brightness, {bool highContrast = false}) {
    final dark = brightness == Brightness.dark;
    final generatedScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xff006a70),
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      contrastLevel: highContrast ? 1 : 0,
    );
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
      surface: Color(dark ? 0xff101819 : 0xfff5fafa),
      surfaceContainer: Color(dark ? 0xff202c2d : 0xffe7f0f0),
      onSurface: Color(dark ? 0xffe1ebea : 0xff192324),
      onSurfaceVariant: Color(dark ? 0xffbacbcd : 0xff465a5c),
      surfaceTint: Color(dark ? 0xff78d5da : 0xff006a70),
      inversePrimary: Color(dark ? 0xff006a70 : 0xff78d5da),
      primaryFixed: const Color(0xffb9eff0),
      primaryFixedDim: const Color(0xff78d5da),
      onPrimaryFixed: const Color(0xff00363a),
      onPrimaryFixedVariant: const Color(0xff004f55),
      secondaryFixed: const Color(0xffffdbd1),
      secondaryFixedDim: const Color(0xffffb4a3),
      onSecondaryFixed: const Color(0xff5b2117),
      onSecondaryFixedVariant: const Color(0xff76382a),
      tertiaryFixed: const Color(0xffe8ddff),
      tertiaryFixedDim: const Color(0xffcdbdfa),
      onTertiaryFixed: const Color(0xff34255c),
      onTertiaryFixedVariant: const Color(0xff4d3d74),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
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
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 64,
        titleTextStyle: text.headlineSmall,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 84,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        labelType: NavigationRailLabelType.all,
        selectedLabelTextStyle: text.labelLarge,
        unselectedLabelTextStyle: text.labelLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: SadaShapes.surface,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: SadaShapes.sheet,
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: text.dialogTitle,
        backgroundColor: scheme.surfaceContainerLow,
        shape: SadaShapes.surface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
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
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: accessibleButton),
      elevatedButtonTheme: ElevatedButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: accessibleButton,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: SadaShapes.pill,
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.primaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: text.labelLarge?.copyWith(
          color: scheme.onPrimaryContainer,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        extendedTextStyle: text.labelLarge,
        extendedPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: SadaShapes.pill,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHigh,
        linearMinHeight: 4,
        borderRadius: BorderRadius.circular(8),
        strokeCap: StrokeCap.round,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: SadaShapes.surface,
      ),
    );
  }
}
