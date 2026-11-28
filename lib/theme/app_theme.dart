import 'package:flutter/material.dart';

class LiquidProgressPalette {
  LiquidProgressPalette._();

  static const Color red = Color(0xFFEF4444);
  static const Color yellow = Color(0xFFFACC15);
  static const Color lightGreen = Color(0xFF86EFAC);
  static const Color lightGreenVibrant = Color(0xFF4ADE80);
  static const Color green = Color(0xFF16A34A);

  /// Smoothly resolves the liquid progress color across all 4 required stages:
  /// Red -> Yellow -> Light Green -> Green.
  static Color colorForProgress(double progress) {
    final p = progress.clamp(0.0, 1.0);
    if (p < 0.25) {
      return Color.lerp(red, yellow, p / 0.25)!;
    } else if (p < 0.55) {
      return Color.lerp(yellow, lightGreenVibrant, (p - 0.25) / 0.30)!;
    } else if (p < 0.85) {
      return Color.lerp(lightGreenVibrant, green, (p - 0.55) / 0.30)!;
    }
    return green;
  }

  /// Returns a horizontal gradient blending through yellow, red, light green,
  /// and green proportionally along the filled liquid bar.
  static List<Color> liquidGradientForProgress(double progress) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.25) {
      return const [yellow, red];
    } else if (p <= 0.55) {
      return const [red, yellow];
    } else if (p <= 0.85) {
      return const [yellow, lightGreen, lightGreenVibrant];
    } else {
      return const [lightGreenVibrant, green];
    }
  }
}

class AppTheme {
  AppTheme._();

  static const Color _primaryLight = Color(0xFF2563EB);
  static const Color _primaryDark = Color(0xFF3B82F6);

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: _primaryLight,
      onPrimary: Colors.white,
      secondary: Color(0xFF0EA5E9),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF0F172A),
      surfaceContainerHighest: Color(0xFFF1F5F9),
      outlineVariant: Color(0xFFE2E8F0),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF6F8FC),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _primaryLight, width: 1.8),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF6F8FC),
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: _primaryDark,
      onPrimary: Colors.white,
      secondary: Color(0xFF38BDF8),
      surface: Color(0xFF111827),
      onSurface: Color(0xFFF8FAFC),
      surfaceContainerHighest: Color(0xFF1E293B),
      outlineVariant: Color(0xFF283548),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0B1120),
      cardTheme: CardThemeData(
        color: const Color(0xFF111827),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF1F2937)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1E293B),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _primaryDark, width: 1.8),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0B1120),
        foregroundColor: Color(0xFFF8FAFC),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
