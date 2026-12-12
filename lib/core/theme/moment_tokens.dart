import 'package:flutter/material.dart';

/// Brand colors: Aurora Blaugrana (identical in light and dark).
abstract final class MomentColors {
  static const deepBlau = Color(0xFF071B4A);
  static const midnight = Color(0xFF0B1230);
  static const garnet = Color(0xFFA50044);
  static const electric = Color(0xFF1657B8);
  static const pink = Color(0xFFE52B70);
  static const cyan = Color(0xFF55DDF5);

  /// Accent for text, icons and selected states (pink reads on navy; garnet
  /// is too dark there).
  static const primary = pink;
  static const secondary = cyan;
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

  /// Electric Blue to Garnet Red: primary buttons, selected states.
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [electric, garnet],
  );

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [electric, Color(0xFF6A2A9A), garnet],
  );
}

/// Spacing, radius and size tokens. Base unit is 8.
/// Aurora background settings.
abstract final class MomentAurora {
  /// Strength of the coloured light, 0..1.
  static const glow = 0.65;
}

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
    background: Color(0xFFF3F5FF),
    backgroundTint: Color(0xFFE2E7FB),
    surface: Color(0xFFFFFFFF),
    glass: Color(0xB8FFFFFF),
    border: Color(0x99FFFFFF),
    textPrimary: Color(0xFF0B1230),
    textSecondary: Color(0xFF5F6C8C),
    shadow: Color(0x221657B8),
  );

  static const dark = MomentPalette(
    background: MomentColors.deepBlau,
    backgroundTint: MomentColors.midnight,
    surface: Color(0xFF0E1D4F),
    glass: Color(0x99101C48),
    border: Color(0x2455DDF5),
    textPrimary: Color(0xFFF7F8FF),
    textSecondary: Color(0xFFAAB8D0),
    shadow: Color(0x55000000),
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
