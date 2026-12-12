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
  static const fast = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 240);
  static const emphasized = Duration(milliseconds: 380);

  static Duration duration(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  static Curve get curve => Curves.easeOutCubic;
}

abstract final class SadaTheme {
  static final light = build(Brightness.light);
  static final dark = build(Brightness.dark);
  static final highContrastLight = build(Brightness.light, highContrast: true);
  static final highContrastDark = build(Brightness.dark, highContrast: true);

  static ThemeData build(Brightness brightness, {bool highContrast = false}) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff38664f),
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.expressive,
          contrastLevel: highContrast ? 1 : 0,
        ).copyWith(
          primary: Color(
            dark
                ? highContrast
                      ? 0xffc7f5d2
                      : 0xffa3d2b0
                : highContrast
                ? 0xff214632
                : 0xff38664f,
          ),
          onPrimary: Color(dark ? 0xff153b27 : 0xffffffff),
          primaryContainer: Color(
            dark
                ? highContrast
                      ? 0xff19432d
                      : 0xff254c37
                : highContrast
                ? 0xffc1e2ca
                : 0xffd2ead7,
          ),
          onPrimaryContainer: Color(dark ? 0xffd2ead7 : 0xff173d2c),
          secondary: Color(dark ? 0xffe4c78e : 0xff74541c),
          onSecondary: Color(dark ? 0xff3d2c0c : 0xffffffff),
          secondaryContainer: Color(dark ? 0xff594622 : 0xfff2ddb0),
          onSecondaryContainer: Color(dark ? 0xffffe8b8 : 0xff513b16),
          tertiary: Color(dark ? 0xffc9bdf1 : 0xff594782),
          onTertiary: Color(dark ? 0xff30204f : 0xffffffff),
          tertiaryContainer: Color(dark ? 0xff493568 : 0xffe5dff5),
          onTertiaryContainer: Color(dark ? 0xffeee8ff : 0xff403267),
          surface: Color(dark ? 0xff191e18 : 0xffffffff),
          surfaceContainerLowest: Color(dark ? 0xff141813 : 0xfff9f8f3),
          surfaceContainerLow: Color(dark ? 0xff1d231c : 0xfff5f4ed),
          surfaceContainer: Color(dark ? 0xff252c24 : 0xffefeee6),
          surfaceContainerHigh: Color(dark ? 0xff30382e : 0xffe7e8df),
          surfaceContainerHighest: Color(dark ? 0xff394136 : 0xffdfe3d9),
          onSurface: Color(dark ? 0xfff0f3eb : 0xff1d211c),
          onSurfaceVariant: Color(dark ? 0xffc4cdc0 : 0xff454b43),
          outline: Color(dark ? 0xff90988d : 0xff747b70),
          outlineVariant: Color(dark ? 0xff454d43 : 0xffc5cbbf),
          error: Color(dark ? 0xffffb4ab : 0xffba1a1a),
          onError: Color(dark ? 0xff690005 : 0xffffffff),
          errorContainer: Color(dark ? 0xff93000a : 0xffffdad6),
          onErrorContainer: Color(dark ? 0xffffdad6 : 0xff410002),
          inverseSurface: Color(dark ? 0xffe2e4da : 0xff2e322d),
          onInverseSurface: Color(dark ? 0xff30352e : 0xfff0f1ea),
          inversePrimary: Color(dark ? 0xff38664f : 0xffb8d7c1),
          scrim: const Color(0xff000000),
          shadow: const Color(0xff000000),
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
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.42),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
    );
    final accessibleButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16),
      ),
      textStyle: WidgetStatePropertyAll(
        text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 64,
        titleTextStyle: text.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 84,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: SadaShapes.pill,
        labelType: NavigationRailLabelType.all,
        selectedLabelTextStyle: text.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: text.labelMedium,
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
      elevatedButtonTheme: const ElevatedButtonThemeData(
        variant: StyleVariant.material3Expressive,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: SadaShapes.pill,
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.secondaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: text.labelLarge?.copyWith(
          color: scheme.onSecondaryContainer,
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
        extendedTextStyle: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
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
