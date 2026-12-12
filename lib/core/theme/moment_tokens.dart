import 'package:flutter/material.dart';

/// Brand colors (identical in light and dark).
abstract final class MomentColors {
  // Aurora palette.
  static const deepNight = Color(0xFF11152B);
  static const violet = Color(0xFF493B9E);
  static const blue = Color(0xFF536BE5);
  static const cyan = Color(0xFF39BFD1);
  static const lavender = Color(0xFF8C72D9);

  /// Aurora accent: green (deep enough for white text on buttons).
  static const accent = Color(0xFF16A571);
  static const accentGlow = Color(0xFF4FE3B0);

  static const primary = accent;
  static const secondary = lavender;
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
    colors: [Color(0xFF34C98F), primary],
  );

  /// Violet → blue → cyan: the Aurora signature.
  static const auroraGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lavender, blue, cyan],
  );
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lavender, blue, cyan],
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
    background: Color(0xFFF6F4FF),
    backgroundTint: Color(0xFFE5E0FB),
    surface: Color(0xFFFFFFFF),
    glass: Color(0xB8FFFFFF),
    border: Color(0x99FFFFFF),
    textPrimary: Color(0xFF161B3A),
    textSecondary: Color(0xFF7C7FA6),
    shadow: Color(0x22493B9E),
  );

  static const dark = MomentPalette(
    background: MomentColors.deepNight,
    backgroundTint: Color(0xFF221D58),
    surface: Color(0xFF1A1F42),
    glass: Color(0x991A1F42),
    border: Color(0x24FFFFFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFADA8D6),
    shadow: Color(0x40000000),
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
