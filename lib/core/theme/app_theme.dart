import 'package:flutter/material.dart';

import 'moment_tokens.dart';

abstract final class AppTheme {
  /// Overridable so golden tests can use a real font (flutter_test maps the
  /// name "Roboto" to a placeholder font).
  static String fontFamily = 'FCBarcelona';

  /// Condensed display face for big headings and countdown numbers.
  static String displayFamily = 'FCBarcelonaCondensed';

  static ThemeData light() => _build(Brightness.light, MomentPalette.light);
  static ThemeData dark() => _build(Brightness.dark, MomentPalette.dark);

  static ThemeData _build(Brightness brightness, MomentPalette p) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: MomentColors.primary,
          brightness: brightness,
        ).copyWith(
          primary: MomentColors.primary,
          onPrimary: MomentColors.midnight,
          secondary: MomentColors.secondary,
          tertiary: MomentColors.mint,
          error: MomentColors.danger,
          surface: p.surface,
          onSurface: p.textPrimary,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: p.background,
      extensions: [p],
    );

    TextStyle s(double size, FontWeight w, Color c) =>
        TextStyle(fontSize: size, fontWeight: w, color: c, height: 1.25);

    final text = base.textTheme
        .copyWith(
          headlineLarge: s(32, FontWeight.w700, p.textPrimary),
          headlineMedium: s(26, FontWeight.w700, p.textPrimary),
          titleLarge: s(20, FontWeight.w700, p.textPrimary),
          titleMedium: s(16, FontWeight.w600, p.textPrimary),
          bodyLarge: s(16, FontWeight.w400, p.textPrimary),
          bodyMedium: s(14, FontWeight.w400, p.textPrimary),
          bodySmall: s(12, FontWeight.w400, p.textSecondary),
          labelLarge: s(14, FontWeight.w600, p.textPrimary),
        )
        .apply(fontFamily: fontFamily);

    return base.copyWith(
      // The condensed display face for the big headings.
      textTheme: text.copyWith(
        headlineLarge: text.headlineLarge?.copyWith(fontFamily: displayFamily),
        headlineMedium: text.headlineMedium?.copyWith(
          fontFamily: displayFamily,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: p.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MomentDims.inputRadius),
          borderSide: BorderSide.none,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}
