import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/event_theme/event_theme.dart';

import 'package:liquid_glass_renderer/liquid_glass_renderer.dart' as lgr;

/// Real Liquid Glass comes from the `liquid_glass_renderer` package (refraction
/// through a rounded bevel, frost, tint, glint). It needs Impeller; where that
/// is missing (tests, Skia) [LiquidGlassLayer] is not used and callers keep
/// their plain frosted fallback, so content never ends up unreadable.
class LiquidGlassProgram {
  LiquidGlassProgram._();

  static bool get supported => ui.ImageFilter.isShaderFilterSupported;

  /// Loads the package shaders before the first glass is painted.
  static Future<void> load() async {
    if (!supported) return;
    try {
      await lgr.LiquidGlass.precache();
    } catch (_) {}
  }
}

/// Tunables; lengths are logical pixels. Mapped onto the package's
/// `LiquidGlassSettings`.
@immutable
class LiquidGlassStyle {
  const LiquidGlassStyle({
    this.blur = 2.5,
    this.refractionHeight = 12,
    this.refractionAmount = 26,
    this.dispersion = 0,
    this.saturation = 1.1,
    this.brightness = 0.5,
    this.lightAngle = -45,
    this.highlight = 1,
    this.tint,
  });

  static const regular = LiquidGlassStyle();

  static const clear = LiquidGlassStyle(
    blur: 2,
    saturation: 1,
    brightness: 0.1,
  );

  final double blur,
      refractionHeight,
      refractionAmount,
      dispersion,
      saturation,
      brightness,
      lightAngle,
      highlight;
  final Color? tint;
}

/// Paints the glass for its own bounds (clipped to [radius]). Fills its
/// parent; put it under the content, e.g.
/// `Stack([Positioned.fill(child: LiquidGlassLayer(...)), content])`.
class LiquidGlassLayer extends StatelessWidget {
  const LiquidGlassLayer({
    super.key,
    required this.radius,
    this.bottomRadius,
    this.style = LiquidGlassStyle.regular,
  });

  final double radius;

  /// Radius of the lower corners; 0 gives a bottom sheet that is square at
  /// the screen edge.
  final double? bottomRadius;
  final LiquidGlassStyle style;

  @override
  Widget build(BuildContext context) {
    // Clear material: see-through, only the rim refracts and glints.
    final tint = style.tint;
    final settings = lgr.LiquidGlassSettings.ios27Clear();
    final appearance = tint == null
        ? const lgr.LiquidGlassAppearance.ios27Clear()
        : lgr.LiquidGlassAppearance.ios27Clear(tint: tint);
    // The package shapes have one radius; for a flat bottom the shape is made
    // taller than the box and the overflow is clipped.
    final flatBottom = (bottomRadius ?? radius) == 0 && radius > 0;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth, h = c.maxHeight;
          final extra = flatBottom ? radius : 0.0;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minWidth: w,
              maxWidth: w,
              minHeight: h + extra,
              maxHeight: h + extra,
              child: lgr.LiquidGlass.withOwnLayer(
                settings: settings,
                appearance: appearance,
                shape: lgr.LiquidRoundedSuperellipse(borderRadius: radius),
                child: SizedBox(width: w, height: h + extra),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The clear glass pane laid over an event background: only the rim refracts
/// and glints. Empty unless [theme] is the Liquid Glass theme and the engine
/// supports real glass, so other themes never get it.
class ThemeGlassPane extends StatelessWidget {
  const ThemeGlassPane({super.key, required this.theme, required this.radius});

  final EventTheme theme;

  /// Radius of the surface the pane sits on; the pane is inset by 8.
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (!theme.scenes.contains(SceneKind.liquidGlass) ||
        !LiquidGlassProgram.supported) {
      return const SizedBox.shrink();
    }
    return Positioned.fill(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: LiquidGlassLayer(radius: (radius - 8).clamp(8, 40)),
      ),
    );
  }
}
