import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Real Liquid Glass backdrop: refraction at the rim, light and dark
/// material, rim highlight. Fragment shader ported from Vitro
/// (https://github.com/itshedimisawi/vitro, Apache-2.0), see
/// shaders/liquid_glass.frag.
///
/// Needs the Impeller engine ([ui.ImageFilter.isShaderFilterSupported]).
/// Anywhere else (tests, Skia) [LiquidGlassLayer] draws a plain frosted blur,
/// so content never ends up unreadable or blank.
class LiquidGlassProgram {
  LiquidGlassProgram._();

  static ui.FragmentProgram? _program;
  static Future<void>? _loading;
  static bool _failed = false;

  static bool get supported =>
      !_failed && ui.ImageFilter.isShaderFilterSupported;

  static ui.FragmentProgram? get program => _program;

  static Future<void> load() {
    if (!supported) return Future.value();
    return _loading ??= _read();
  }

  static Future<void> _read() async {
    try {
      _program = await ui.FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      );
    } catch (_) {
      _failed = true;
    }
  }
}

/// Tunables, named after Vitro's `Glass`. Lengths are logical pixels.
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

  /// Vitro's `Glass.Regular`: controls and bars.
  static const regular = LiquidGlassStyle();

  /// Vitro's `Glass.Clear`: very see-through.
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

/// Paints the glass backdrop for its own bounds (clipped to [radius]).
/// Fills its parent; put it under the content, e.g.
/// `Stack([Positioned.fill(child: LiquidGlassLayer(...)), content])`.
class LiquidGlassLayer extends StatefulWidget {
  const LiquidGlassLayer({
    super.key,
    required this.radius,
    this.bottomRadius,
    this.style = LiquidGlassStyle.regular,
  });

  final double radius;

  /// Radius of the lower corners; defaults to [radius]. 0 for a bottom sheet.
  final double? bottomRadius;
  final LiquidGlassStyle style;

  @override
  State<LiquidGlassLayer> createState() => _LiquidGlassLayerState();
}

class _LiquidGlassLayerState extends State<LiquidGlassLayer> {
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    if (LiquidGlassProgram.supported && LiquidGlassProgram.program == null) {
      LiquidGlassProgram.load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  ui.ImageFilter? _filter(BuildContext context) {
    final program = LiquidGlassProgram.program;
    if (program == null || !LiquidGlassProgram.supported) return null;
    final s = widget.style;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final a = s.lightAngle * math.pi / 180;
    final tint = s.tint;
    final shader = _shader ??= program.fragmentShader();
    // Indices 0 and 1 (uSize) are filled in by the engine.
    var i = 2;
    void f(double v) => shader.setFloat(i++, v);
    f(widget.radius * dpr);
    f(s.refractionHeight * dpr);
    f(s.refractionAmount * dpr);
    f(s.dispersion);
    f(s.saturation);
    f(s.brightness);
    f(s.highlight);
    f(dpr);
    f(math.sin(a));
    f(-math.cos(a));
    f(dark ? 1 : 0);
    f(tint == null ? 0 : tint.r);
    f(tint == null ? 0 : tint.g);
    f(tint == null ? 0 : tint.b);
    f(tint == null ? 0 : tint.a * 0.85);
    f((widget.bottomRadius ?? widget.radius) * dpr);
    return ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(shader),
      inner: ui.ImageFilter.blur(
        sigmaX: s.blur * 0.57735 + 0.5,
        sigmaY: s.blur * 0.57735 + 0.5,
        tileMode: TileMode.clamp,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shaderFilter = _filter(context);
    return SizedBox.expand(
      child: IgnorePointer(
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(widget.radius),
            bottom: Radius.circular(widget.bottomRadius ?? widget.radius),
          ),
          child: BackdropFilter(
            filter: shaderFilter ?? ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
