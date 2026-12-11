import 'package:flutter/material.dart';

/// Brand colors (identical in light and dark).
abstract final class MomentColors {
  static const primary = Color(0xFF5577EE);
  static const secondary = Color(0xFFA99AF4);
  static const mint = Color(0xFF79CEB5);
  static const danger = Color(0xFFF07883);
  static const warning = Color(0xFFF3B75F);
  static const success = Color(0xFF79CEB5);

  // Calendar categories (lunar/solar calendar spec).
  static const solarDate = Color(0xFF20283A);
  static const lunarDate = Color(0xFF8993A5);
  static const holiday = danger;
  static const personalEvent = secondary;
  static const task = mint;

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6E8DF5), primary],
  );
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C9BF7), Color(0xFF5577EE), Color(0xFFA99AF4)],
  );
}

/// Spacing, radius and size tokens. Base unit is 8.
abstract final class MomentDims {
  static const double unit = 8;
  static const double screenPadding = 20;
  static const double cardRadius = 24;
  static const double buttonRadius = 16;
  static const double inputRadius = 14;
  static const double buttonHeight = 52;
  static const double iconSize = 24;

  static const double xs = unit / 2;
  static const double sm = unit;
  static const double md = unit * 2;
  static const double lg = unit * 3;
  static const double xl = unit * 4;
}

/// Colors that change between light and dark mode.
@immutable
class MomentPalette extends ThemeExtension<MomentPalette> {
  const MomentPalette({
    required this.background,
    required this.backgroundTint,
    required this.surface,
    required this.glass,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.shadow,
  });

  final Color background;
  final Color backgroundTint;
  final Color surface;
  final Color glass;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color shadow;

  static const light = MomentPalette(
    background: Color(0xFFF4F6FA),
    backgroundTint: Color(0xFFE6EBFB),
    surface: Color(0xFFFFFFFF),
    glass: Color(0xB8FFFFFF),
    border: Color(0x99FFFFFF),
    textPrimary: Color(0xFF20283A),
    textSecondary: Color(0xFF8993A5),
    shadow: Color(0x145577EE),
  );

  static const dark = MomentPalette(
    background: Color(0xFF111522),
    backgroundTint: Color(0xFF1B2140),
    surface: Color(0xFF1B2030),
    glass: Color(0x991B2030),
    border: Color(0x1FFFFFFF),
    textPrimary: Color(0xFFEDF0F7),
    textSecondary: Color(0xFF8F99AD),
    shadow: Color(0x33000000),
  );

  @override
  MomentPalette copyWith({
    Color? background,
    Color? backgroundTint,
    Color? surface,
    Color? glass,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? shadow,
  }) => MomentPalette(
    background: background ?? this.background,
    backgroundTint: backgroundTint ?? this.backgroundTint,
    surface: surface ?? this.surface,
    glass: glass ?? this.glass,
    border: border ?? this.border,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    shadow: shadow ?? this.shadow,
  );

  @override
  MomentPalette lerp(ThemeExtension<MomentPalette>? other, double t) {
    if (other is! MomentPalette) return this;
    return MomentPalette(
      background: Color.lerp(background, other.background, t)!,
      backgroundTint: Color.lerp(backgroundTint, other.backgroundTint, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension MomentThemeX on BuildContext {
  MomentPalette get palette => Theme.of(this).extension<MomentPalette>()!;
}
