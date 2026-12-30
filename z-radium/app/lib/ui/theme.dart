import 'package:flutter/material.dart';

abstract final class Brand {
  static const purple = Color(0xFF5B2EE0);
  static const ink = Color(0xFF2A1470);
  static const like = Color(0xFFFF5A6A);
  static const save = Color(0xFFF5C451);
  static const archive = Color(0xFFC9A2FF);
  static const switchOn = Color(0xFF3F9A6B);
}

/// Display type for headlines, UI type for everything else.
abstract final class AppText {
  static TextStyle headline(double size, {Color? color}) => TextStyle(
        fontFamily: 'InstrumentSerif',
        fontSize: size,
        height: 1.04,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle ui(double size, {FontWeight weight = FontWeight.w400, Color? color, double? height}) => TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: weight,
        fontVariations: [FontVariation('wght', (weight.index + 1) * 100.0)],
        color: color,
        height: height,
      );

  static TextStyle wordmark(double size, {Color? color}) => TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: size,
        fontWeight: FontWeight.w600,
        fontVariations: const [FontVariation('wght', 600)],
        letterSpacing: -0.4,
        color: color,
      );
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.purple,
    brightness: brightness,
    surface: dark ? const Color(0xFF121315) : const Color(0xFFFBFAF7),
  ).copyWith(
    primary: dark ? const Color(0xFFB9A4FF) : Brand.purple,
    surfaceContainerLow: dark ? const Color(0xFF1B1C1F) : const Color(0xFFF1EFEA),
    surfaceContainer: dark ? const Color(0xFF26282C) : const Color(0xFFE7E4DD),
    onSurfaceVariant: dark ? const Color(0xFFA3A6AB) : const Color(0xFF5F5B54),
    outlineVariant: dark ? const Color(0xFF2C2E33) : const Color(0xFFE2DED6),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Inter',
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppText.headline(30, color: scheme.onSurface),
    ),
    listTileTheme: ListTileThemeData(
      tileColor: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Brand.switchOn : null,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Colors.white : null,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
