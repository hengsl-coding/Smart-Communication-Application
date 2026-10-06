import 'package:flutter/material.dart';

/// Elderly-friendly theme (Chapter 3 accessibility NFRs): body text of at
/// least 18sp, touch targets of at least 48dp (56dp for main buttons) and a
/// high-contrast colour scheme.
abstract final class AppTheme {
  static const Color sosRed = Color(0xFFC62828);
  static const Color safeGreen = Color(0xFF2E7D32);

  static const Size _mainButtonSize = Size(64, 56);
  static const TextStyle _buttonText = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );

  /// [highContrast] (Profile & Accessibility) uses the strongest contrast
  /// level of the same colour scheme.
  static ThemeData light({bool highContrast = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0D47A1),
      contrastLevel: highContrast ? 1.0 : 0.0,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme;

    return base.copyWith(
      textTheme: text.copyWith(
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 20),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 18),
        bodySmall: text.bodySmall?.copyWith(fontSize: 16),
        titleLarge: text.titleLarge?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: text.titleMedium?.copyWith(
          fontSize: 21,
          fontWeight: FontWeight.w600,
        ),
        labelLarge: text.labelLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _mainButtonSize,
          textStyle: _buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _mainButtonSize,
          textStyle: _buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        labelStyle: TextStyle(fontSize: 18),
        errorStyle: TextStyle(fontSize: 16),
        errorMaxLines: 3,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: TextStyle(fontSize: 18),
      ),
    );
  }
}
