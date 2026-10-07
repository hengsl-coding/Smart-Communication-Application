import 'package:flutter/material.dart';

/// One feature's colours: a light [container] for its tile and a strong
/// [accent] for its icon badge, with [onContainer] text that keeps WCAG AA
/// contrast on the container.
class FeatureColors {
  const FeatureColors({
    required this.container,
    required this.accent,
    required this.onContainer,
  });

  final Color container;
  final Color accent;
  final Color onContainer;
}

/// Elderly-friendly Material 3 theme (Chapter 3 accessibility NFRs): body
/// text of at least 18sp, touch targets of at least 48dp (56dp+ for main
/// buttons), WCAG AA contrast, and an optional high-contrast mode.
///
/// The look is soft and modern: tinted background, borderless rounded cards,
/// filled inputs, pill-shaped buttons and one accent colour per feature so
/// the home screen is easy to scan.
abstract final class AppTheme {
  static const Color sosRed = Color(0xFFC62828);
  static const Color safeGreen = Color(0xFF2E7D32);
  static const Color brand = Color(0xFF3949AB);

  /// Corner radii used across the app.
  static const double radiusLarge = 24;
  static const double radius = 18;
  static const double radiusSmall = 12;

  /// Accent colours of the home features.
  static const FeatureColors messages = FeatureColors(
    container: Color(0xFFE8EAF6),
    accent: Color(0xFF3949AB),
    onContainer: Color(0xFF1A237E),
  );
  static const FeatureColors contacts = FeatureColors(
    container: Color(0xFFE0F2F1),
    accent: Color(0xFF00796B),
    onContainer: Color(0xFF004D40),
  );
  static const FeatureColors reminders = FeatureColors(
    container: Color(0xFFFFF3E0),
    accent: Color(0xFFE65100),
    onContainer: Color(0xFF7A2E00),
  );
  static const FeatureColors safeZone = FeatureColors(
    container: Color(0xFFE8F5E9),
    accent: Color(0xFF2E7D32),
    onContainer: Color(0xFF1B5E20),
  );
  static const FeatureColors fall = FeatureColors(
    container: Color(0xFFF3E5F5),
    accent: Color(0xFF7B1FA2),
    onContainer: Color(0xFF4A148C),
  );
  static const FeatureColors scam = FeatureColors(
    container: Color(0xFFFFEBEE),
    accent: Color(0xFFC62828),
    onContainer: Color(0xFF8E0000),
  );
  static const FeatureColors voice = FeatureColors(
    container: Color(0xFFE3F2FD),
    accent: Color(0xFF1565C0),
    onContainer: Color(0xFF0D3C78),
  );

  /// Background gradient of the well-being chat card and the sign-in header.
  static const List<Color> chatGradient = [
    Color(0xFF6A1B9A),
    Color(0xFFAD1457),
  ];
  static const List<Color> brandGradient = [
    Color(0xFF283593),
    Color(0xFF1565C0),
  ];

  static const Size _mainButtonSize = Size(64, 60);
  static const TextStyle _buttonText = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );

  /// [highContrast] (Profile & Accessibility) uses the strongest contrast
  /// level of the colour scheme and visible outlines.
  static ThemeData light({bool highContrast = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      contrastLevel: highContrast ? 1.0 : 0.0,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme;
    final background = highContrast
        ? scheme.surface
        : scheme.surfaceContainerLowest;
    final cardColor = highContrast
        ? scheme.surface
        : scheme.surfaceContainerLow;
    final outline = BorderSide(
      color: highContrast ? scheme.onSurface : Colors.transparent,
      width: highContrast ? 2 : 0,
    );
    RoundedRectangleBorder rounded(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w800,
        ),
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
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: outline,
        ),
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _mainButtonSize,
          textStyle: _buttonText,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: rounded(radius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _mainButtonSize,
          textStyle: _buttonText,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: rounded(radius),
          side: BorderSide(
            color: highContrast ? scheme.onSurface : scheme.outlineVariant,
            width: highContrast ? 2 : 1.5,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          shape: rounded(radiusSmall),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        shape: rounded(radius),
        extendedTextStyle: _buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: highContrast
            ? scheme.surface
            : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(
            color: highContrast ? scheme.onSurface : scheme.outlineVariant,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(
            color: highContrast ? scheme.onSurface : scheme.outlineVariant,
            width: highContrast ? 2 : 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.primary, width: 2.5),
        ),
        labelStyle: const TextStyle(fontSize: 18),
        errorStyle: const TextStyle(fontSize: 16),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: rounded(radius),
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 17,
          color: scheme.onSurfaceVariant,
        ),
      ),
      dialogTheme: DialogThemeData(shape: rounded(radiusLarge)),
      chipTheme: ChipThemeData(shape: rounded(radiusSmall)),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: const TextStyle(fontSize: 18),
        shape: rounded(radiusSmall),
      ),
    );
  }
}
