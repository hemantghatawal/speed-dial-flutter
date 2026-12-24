import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Material 3 theme factory.
///
/// [seed] is the user's accent color; when null the caller passes the
/// wallpaper-derived dynamic scheme (Material You) if available.
class AppTheme {
  const AppTheme._();

  static const Color fallbackSeed = Color(0xFF3D5AFE);

  static ThemeData light({Color? seed, ColorScheme? dynamicScheme}) =>
      _base(_scheme(Brightness.light, seed, dynamicScheme));

  static ThemeData dark({Color? seed, ColorScheme? dynamicScheme}) =>
      _base(_scheme(Brightness.dark, seed, dynamicScheme));

  static ColorScheme _scheme(
    Brightness brightness,
    Color? seed,
    ColorScheme? dynamicScheme,
  ) {
    // An explicit accent always wins; dynamic color is the "auto" setting.
    if (seed == null && dynamicScheme != null) return dynamicScheme;
    return ColorScheme.fromSeed(
      seedColor: seed ?? fallbackSeed,
      brightness: brightness,
    );
  }

  static ThemeData _base(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        surfaceTintColor: scheme.surfaceTint,
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

/// Accent palette offered in appearance settings. `null` = dynamic (Material You).
const List<Color?> kAccentChoices = [
  null,
  Color(0xFF3D5AFE), // indigo
  Color(0xFF00897B), // teal
  Color(0xFFD81B60), // pink
  Color(0xFFF4511E), // deep orange
  Color(0xFF43A047), // green
  Color(0xFF8E24AA), // purple
  Color(0xFF546E7A), // blue grey
];
