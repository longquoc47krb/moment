import 'package:flutter/material.dart';

/// Liquid Glass material library: pure data, no widgets.
///
/// Every material has its own opacity, blur, reflection, gradient and shadow
/// for light and dark mode. Ranges follow the design spec: fill 55-75 %,
/// blur 20-35 px, border 25-40 %, highlight 15-30 %, radius 22-30, shadow
/// blur 12-24. Widgets and the Android widget layouts read the same numbers
/// (the widget scrims in res/drawable mirror [GlassMaterial.base]).
enum GlassMaterial {
  /// Main surface for cards.
  base,

  /// Floating panel: more opaque, stronger shadow, brighter rim.
  elevated,

  /// Heavily frosted: highest blur, lowest see-through.
  frosted,

  /// Almost transparent: lets the background refract through.
  clear,

  /// Tinted by an accent colour (use with `tint:`).
  tint,
}

@immutable
class GlassSpec {
  const GlassSpec({
    required this.fillTop,
    required this.fillBottom,
    required this.blur,
    required this.borderTop,
    required this.borderBottom,
    required this.highlight,
    required this.shadowAlpha,
    required this.shadowBlur,
    required this.shadowDy,
    this.radius = 24,
  });

  /// Fill opacity at the top / bottom edge (0..1). Gradient gives depth.
  final double fillTop, fillBottom;

  /// Backdrop blur sigma in logical pixels (used only when blur is enabled).
  final double blur;

  /// Rim brightness: bright where light hits (top), faint at the bottom.
  final double borderTop, borderBottom;

  /// Peak opacity of the specular highlight on the upper part of the glass.
  final double highlight;
  final double shadowAlpha, shadowBlur, shadowDy;
  final double radius;
}

abstract final class GlassSpecs {
  static GlassSpec of(GlassMaterial m, {required bool dark}) =>
      dark ? _dark[m]! : _light[m]!;

  static const _light = {
    GlassMaterial.base: GlassSpec(
      fillTop: 0.74,
      fillBottom: 0.58,
      blur: 24,
      borderTop: 0.40,
      borderBottom: 0.16,
      highlight: 0.24,
      shadowAlpha: 0.10,
      shadowBlur: 20,
      shadowDy: 8,
    ),
    GlassMaterial.elevated: GlassSpec(
      fillTop: 0.82,
      fillBottom: 0.68,
      blur: 28,
      borderTop: 0.46,
      borderBottom: 0.20,
      highlight: 0.28,
      shadowAlpha: 0.16,
      shadowBlur: 24,
      shadowDy: 12,
      radius: 28,
    ),
    GlassMaterial.frosted: GlassSpec(
      fillTop: 0.70,
      fillBottom: 0.62,
      blur: 35,
      borderTop: 0.32,
      borderBottom: 0.14,
      highlight: 0.16,
      shadowAlpha: 0.08,
      shadowBlur: 16,
      shadowDy: 6,
    ),
    GlassMaterial.clear: GlassSpec(
      fillTop: 0.42,
      fillBottom: 0.26,
      blur: 20,
      borderTop: 0.36,
      borderBottom: 0.14,
      highlight: 0.30,
      shadowAlpha: 0.06,
      shadowBlur: 12,
      shadowDy: 4,
    ),
    GlassMaterial.tint: GlassSpec(
      fillTop: 0.66,
      fillBottom: 0.52,
      blur: 24,
      borderTop: 0.40,
      borderBottom: 0.18,
      highlight: 0.22,
      shadowAlpha: 0.12,
      shadowBlur: 20,
      shadowDy: 8,
    ),
  };

  static const _dark = {
    GlassMaterial.base: GlassSpec(
      fillTop: 0.66,
      fillBottom: 0.52,
      blur: 24,
      borderTop: 0.26,
      borderBottom: 0.08,
      highlight: 0.15,
      shadowAlpha: 0.38,
      shadowBlur: 22,
      shadowDy: 10,
    ),
    GlassMaterial.elevated: GlassSpec(
      fillTop: 0.74,
      fillBottom: 0.60,
      blur: 28,
      borderTop: 0.32,
      borderBottom: 0.10,
      highlight: 0.18,
      shadowAlpha: 0.48,
      shadowBlur: 24,
      shadowDy: 14,
      radius: 28,
    ),
    GlassMaterial.frosted: GlassSpec(
      fillTop: 0.70,
      fillBottom: 0.60,
      blur: 35,
      borderTop: 0.22,
      borderBottom: 0.07,
      highlight: 0.12,
      shadowAlpha: 0.30,
      shadowBlur: 18,
      shadowDy: 8,
    ),
    GlassMaterial.clear: GlassSpec(
      fillTop: 0.34,
      fillBottom: 0.20,
      blur: 20,
      borderTop: 0.26,
      borderBottom: 0.08,
      highlight: 0.18,
      shadowAlpha: 0.22,
      shadowBlur: 14,
      shadowDy: 6,
    ),
    GlassMaterial.tint: GlassSpec(
      fillTop: 0.60,
      fillBottom: 0.46,
      blur: 24,
      borderTop: 0.28,
      borderBottom: 0.09,
      highlight: 0.16,
      shadowAlpha: 0.34,
      shadowBlur: 20,
      shadowDy: 10,
    ),
  };

  /// Glass body colours. Light: frost white to ice blue. Dark: deep navy to
  /// charcoal. A [tint] pulls both towards the accent but keeps contrast.
  static (Color, Color) body({required bool dark, Color? tint}) {
    final top = dark ? const Color(0xFF1E2A44) : const Color(0xFFFFFFFF);
    final bottom = dark ? const Color(0xFF141B2D) : const Color(0xFFEAF1FF);
    if (tint == null) return (top, bottom);
    final k = dark ? 0.22 : 0.16;
    return (Color.lerp(top, tint, k)!, Color.lerp(bottom, tint, k * 1.4)!);
  }
}
