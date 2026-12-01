import 'package:flutter/material.dart';

/// High-contrast Light and Dark POS themes with large touch targets.
class AppTheme {
  AppTheme._();

  static const Color _lightPrimary = Color(0xFF0F4C81);
  static const Color _lightSecondary = Color(0xFF15803D);
  static const Color _lightError = Color(0xFFB91C1C);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightBackground = Color(0xFFF3F5F8);
  static const Color _lightOnSurface = Color(0xFF111827);
  static const Color _lightOutline = Color(0xFF9CA3AF);

  static const Color _darkPrimary = Color(0xFF60A5FA);
  static const Color _darkSecondary = Color(0xFF4ADE80);
  static const Color _darkError = Color(0xFFF87171);
  static const Color _darkSurface = Color(0xFF1E293B);
  static const Color _darkBackground = Color(0xFF0F172A);
  static const Color _darkOnSurface = Color(0xFFF8FAFC);
  static const Color _darkOutline = Color(0xFF475569);

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: _lightPrimary,
      onPrimary: Colors.white,
      secondary: _lightSecondary,
      onSecondary: Colors.white,
      error: _lightError,
      onError: Colors.white,
      surface: _lightSurface,
      onSurface: _lightOnSurface,
      outline: _lightOutline,
    );
    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: _lightBackground,
      cardBorder: const Color(0xFFD1D5DB),
      mutedText: const Color(0xFF374151),
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: _darkPrimary,
      onPrimary: Color(0xFF0F172A),
      secondary: _darkSecondary,
      onSecondary: Color(0xFF0F172A),
      error: _darkError,
      onError: Color(0xFF0F172A),
      surface: _darkSurface,
      onSurface: _darkOnSurface,
      outline: _darkOutline,
    );
    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: _darkBackground,
      cardBorder: const Color(0xFF334155),
      mutedText: const Color(0xFFCBD5E1),
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color cardBorder,
    required Color mutedText,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: cardBorder),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurface,
        ),
        bodyMedium: TextStyle(fontSize: 15, color: mutedText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outline, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outline, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.primary, width: 2.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(120, 52),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(100, 52),
          side: BorderSide(color: colorScheme.outline, width: 1.5),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
