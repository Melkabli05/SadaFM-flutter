import 'package:material_ui/material_ui.dart';

abstract final class Space {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0;
}

abstract final class SadaTheme {
  static final light = build(Brightness.light);
  static final dark = build(Brightness.dark);

  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff38664f),
          brightness: brightness,
        ).copyWith(
          primary: Color(dark ? 0xffa3d2b0 : 0xff38664f),
          onPrimary: Color(dark ? 0xff153b27 : 0xffffffff),
          primaryContainer: Color(dark ? 0xff254c37 : 0xffd2ead7),
          onPrimaryContainer: Color(dark ? 0xffd2ead7 : 0xff173d2c),
          secondaryContainer: Color(dark ? 0xff594622 : 0xfff2ddb0),
          onSecondaryContainer: Color(dark ? 0xfff2ddb0 : 0xff513b16),
          surface: Color(dark ? 0xff191e18 : 0xffffffff),
          surfaceContainerLowest: Color(dark ? 0xff141813 : 0xfff9f8f3),
          surfaceContainerLow: Color(dark ? 0xff1d231c : 0xfff5f4ed),
          surfaceContainer: Color(dark ? 0xff252c24 : 0xffefeee6),
          surfaceContainerHigh: Color(dark ? 0xff30382e : 0xffe7e8df),
          onSurface: Color(dark ? 0xffe3e9df : 0xff1d211c),
          onSurfaceVariant: Color(dark ? 0xffc4cdc0 : 0xff454b43),
          tertiary: Color(dark ? 0xffc9bdf1 : 0xff594782),
          tertiaryContainer: Color(dark ? 0xff493568 : 0xffe5dff5),
          onTertiaryContainer: Color(dark ? 0xffe5dff5 : 0xff403267),
          secondary: Color(dark ? 0xffe4c78e : 0xff74541c),
          onSecondary: Color(dark ? 0xff3d2c0c : 0xffffffff),
        );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
    );
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      textTheme: base.textTheme.copyWith(
        displaySmall: base.textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        height: 80,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        shape: shape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainer,
        selectedColor: scheme.primaryContainer,
        labelStyle: TextStyle(color: scheme.onSurface),
      ),
      listTileTheme: const ListTileThemeData(minTileHeight: 64),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
