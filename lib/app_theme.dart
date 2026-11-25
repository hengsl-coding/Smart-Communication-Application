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

/// Elderly-friendly Material 3 theme following the "Voice Assist — Safety
/// Support" UI design (Figma, `Demo version/`): deep navy headers, teal
/// actions, white and light-grey surfaces, orange for reminders and the
/// well-being chat, and red only for emergencies.
///
/// Accessibility (Chapter 3 NFRs, design brief): body text of at least
/// 17–18sp, touch targets of at least 48dp (56dp+ for main buttons) and WCAG
/// AA contrast. White text sits on the darker teal ([tealDark]) because the
/// design's lighter teal is below 4.5:1 for normal-size text.
abstract final class AppTheme {
  // Design palette (src/index.css of the design).
  static const Color navy = Color(0xFF1A2B4A);
  static const Color navyLight = Color(0xFF243659);
  static const Color teal = Color(0xFF0E9D8E);
  // 4.9:1 on [surface], 4.8:1 on [tealSurface], 5.2:1 under white text.
  static const Color tealDark = Color(0xFF087A6D);
  static const Color tealSurface = Color(0xFFE8F7F5);
  static const Color surface = Color(0xFFF5F7FA);
  static const Color border = Color(0xFFD0DAE8);
  static const Color mutedText = Color(0xFF5C7099);
  static const Color headerMuted = Color(0xFF8BA3C7);
  static const Color orange = Color(0xFFF5820D);

  /// The design's orange, darkened so white text on it passes WCAG AA.
  static const Color orangeDark = Color(0xFFB45309);
  static const Color orangeSurface = Color(0xFFFFF3E0);
  static const Color indigoSurface = Color(0xFFEEF2FF);

  static const Color sosRed = Color(0xFFD32F2F);
  static const Color sosSurface = Color(0xFFFFEBEE);
  static const Color safeGreen = Color(0xFF2E7D32);
  static const Color safeSurface = Color(0xFFE8F5EE);
  static const Color brand = navy;

  /// Corner radii used across the app.
  static const double radiusLarge = 24;
  static const double radius = 16;
  static const double radiusSmall = 12;

  /// Feature colours (tiles, banners, icon badges).
  static const FeatureColors messages = FeatureColors(
    container: tealSurface,
    accent: tealDark,
    onContainer: Color(0xFF075E54),
  );
  static const FeatureColors contacts = FeatureColors(
    container: indigoSurface,
    accent: navy,
    onContainer: navy,
  );
  static const FeatureColors reminders = FeatureColors(
    container: orangeSurface,
    accent: Color(0xFFD86A00),
    onContainer: Color(0xFF8A3B00),
  );
  static const FeatureColors safeZone = FeatureColors(
    container: tealSurface,
    accent: tealDark,
    onContainer: Color(0xFF075E54),
  );
  static const FeatureColors fall = FeatureColors(
    container: indigoSurface,
    accent: navyLight,
    onContainer: navy,
  );
  static const FeatureColors scam = FeatureColors(
    container: sosSurface,
    accent: sosRed,
    onContainer: Color(0xFFB71C1C),
  );
  static const FeatureColors voice = FeatureColors(
    container: indigoSurface,
    accent: navy,
    onContainer: navy,
  );

  /// The well-being chat is orange in the design; the sign-in header navy.
  static const List<Color> chatGradient = [
    Color(0xFFF5820D),
    Color(0xFFE06A00),
  ];
  static const List<Color> brandGradient = [navy, navy];

  static const Size _mainButtonSize = Size(64, 58);
  static const TextStyle _buttonText = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 19,
    fontWeight: FontWeight.w700,
  );

  /// [highContrast] (Profile & Accessibility) uses the strongest contrast
  /// level of the colour scheme and visible outlines.
  /// Design fonts: Nunito for body text, DM Sans for headings.
  static const String bodyFont = 'Nunito';
  static const String displayFont = 'DMSans';

  static ThemeData light({bool highContrast = false}) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: navy,
          contrastLevel: highContrast ? 1.0 : 0.0,
        ).copyWith(
          primary: highContrast ? navy : tealDark,
          onPrimary: Colors.white,
          secondary: navy,
          onSecondary: Colors.white,
          error: sosRed,
          onError: Colors.white,
          surface: Colors.white,
          onSurface: navy,
          onSurfaceVariant: highContrast ? navy : mutedText,
          outline: highContrast ? navy : const Color(0xFF8193B2),
          outlineVariant: highContrast ? navy : border,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Colors.white,
          surfaceContainer: surface,
          surfaceContainerHighest: const Color(0xFFE8ECF0),
        );
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: bodyFont,
    );
    final text = base.textTheme.apply(bodyColor: navy, displayColor: navy);
    TextStyle? display(TextStyle? style) =>
        style?.copyWith(fontFamily: displayFont);
    final outline = BorderSide(
      color: highContrast ? navy : Colors.transparent,
      width: highContrast ? 2 : 0,
    );
    RoundedRectangleBorder rounded(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

    return base.copyWith(
      // Screens slide and fade in gently (Android's modern transition).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      scaffoldBackgroundColor: highContrast ? Colors.white : surface,
      textTheme: text.copyWith(
        displaySmall: display(text.displaySmall),
        headlineLarge: display(text.headlineLarge),
        headlineMedium: display(text.headlineMedium)?.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        headlineSmall: display(text.headlineSmall)
            ?.copyWith(fontSize: 26, fontWeight: FontWeight.w800),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 19),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 17),
        bodySmall: text.bodySmall?.copyWith(fontSize: 16),
        titleLarge: display(text.titleLarge)
            ?.copyWith(fontSize: 24, fontWeight: FontWeight.w800),
        titleMedium: text.titleMedium?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        labelLarge: text.labelLarge?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      // Every inner screen has the design's navy header.
      appBarTheme: const AppBarTheme(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: 72,
        iconTheme: IconThemeData(color: Colors.white, size: 28),
        actionsIconTheme: IconThemeData(color: Colors.white, size: 28),
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: highContrast ? 0 : 1,
        shadowColor: navy.withValues(alpha: 0.12),
        color: Colors.white,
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
          backgroundColor: highContrast ? navy : tealDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: rounded(radius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _mainButtonSize,
          textStyle: _buttonText,
          foregroundColor: navy,
          backgroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: rounded(radius),
          side: const BorderSide(color: navy, width: 2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: tealDark,
          textStyle: const TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          shape: rounded(radiusSmall),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: highContrast ? navy : tealDark,
        foregroundColor: Colors.white,
        shape: rounded(radius),
        extendedTextStyle: _buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: border, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: highContrast ? navy : border, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: tealDark, width: 2.5),
        ),
        labelStyle: const TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 18,
          color: mutedText,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 18,
          color: navy,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: const TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 17,
          color: AppTheme.mutedText,
        ),
        prefixIconColor: mutedText,
        suffixIconColor: mutedText,
        errorStyle: const TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 16,
        ),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: rounded(radius),
        iconColor: navy,
        titleTextStyle: const TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: navy,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 16,
          color: highContrast ? navy : mutedText,
        ),
      ),
      // Selected choices are navy (repeat, speech rate, text size …).
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 52)),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? navy : Colors.white,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? Colors.white : navy,
          ),
          side: const WidgetStatePropertyAll(BorderSide(color: border)),
        ),
      ),
      // Design: the chosen option is teal, with a teal outline.
      chipTheme: ChipThemeData(
        shape: rounded(radiusSmall),
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: highContrast ? navy : tealDark, width: 2)
              : const BorderSide(color: border),
        ),
        backgroundColor: Colors.white,
        selectedColor: tealSurface,
        checkmarkColor: highContrast ? navy : tealDark,
        // Chip icons stay dark when chosen (Material made them white on the
        // light selected colour, so they almost disappeared).
        iconTheme: const IconThemeData(color: navy, size: 18),
        labelStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: navy,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: bodyFont,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: highContrast ? navy : tealDark,
        ),
      ),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.padded,
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? tealDark : border,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      navigationBarTheme: NavigationBarThemeData(
        // Compact: the icon and its label, without empty space below.
        height: 56,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tealSurface,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: states.contains(WidgetState.selected) ? tealDark : mutedText,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected) ? tealDark : mutedText,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: rounded(radiusLarge),
        backgroundColor: Colors.white,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: tealDark),
      dividerTheme: const DividerThemeData(color: border),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: navy,
        contentTextStyle: const TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 18,
          color: Colors.white,
        ),
        shape: rounded(radiusSmall),
      ),
    );
  }
}
