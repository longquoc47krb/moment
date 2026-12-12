import 'dart:ui';

import 'package:flutter/material.dart';

import '../../domain/event_theme/event_theme.dart';
import '../event_theme/event_background.dart';
import '../glass/glass_materials.dart';
import '../glass/liquid_glass_layer.dart';
import '../theme/moment_tokens.dart';

/// Liquid Glass card. The look comes from [GlassMaterial]: a vertical fill
/// gradient, a rim that is bright at the top and faint at the bottom, a soft
/// specular highlight and a two-layer shadow. [blur] adds a real backdrop
/// blur and should be used sparingly (nav bar, sheets, floating cards)
/// because BackdropFilter is costly inside long lists.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(MomentDims.md),
    this.radius = MomentDims.cardRadius,
    this.blur = false,
    this.onTap,
    this.color,
    this.material = GlassMaterial.base,
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool blur;
  final VoidCallback? onTap;

  /// Overrides the glass body colour entirely (legacy; prefer [tint]).
  final Color? color;
  final GlassMaterial material;

  /// Accent the glass is dyed with (see [GlassMaterial.tint]).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final spec = GlassSpecs.of(material, dark: dark);
    final (top, bottom) = GlassSpecs.body(dark: dark, tint: tint);
    final borderRadius = BorderRadius.circular(radius);
    final inner = BorderRadius.circular((radius - 1).clamp(0, radius));

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: content,
        ),
      );
    }

    // Real refraction (Vitro shader) replaces the plain blur where supported.
    final liquid = blur && LiquidGlassProgram.supported;

    final fill = liquid
        ? BoxDecoration(borderRadius: inner)
        : color != null
        ? BoxDecoration(color: color, borderRadius: inner)
        : BoxDecoration(
            borderRadius: inner,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                top.withValues(alpha: spec.fillTop),
                bottom.withValues(alpha: spec.fillBottom),
              ],
            ),
          );

    // Rim: a 1px gradient frame around the glass (refraction at the edge).
    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: spec.borderTop),
            Colors.white.withValues(alpha: spec.borderBottom),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: spec.shadowAlpha),
            blurRadius: spec.shadowBlur,
            offset: Offset(0, spec.shadowDy),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: spec.shadowAlpha * 0.4),
            blurRadius: spec.shadowBlur * 0.3,
            offset: Offset(0, spec.shadowDy * 0.25),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: DecoratedBox(
          decoration: fill,
          child: Stack(
            children: [
              if (liquid)
                Positioned.fill(
                  child: LiquidGlassLayer(
                    radius: inner.topLeft.x,
                    style: _liquidStyle(spec),
                  ),
                ),
              // Specular highlight: light falling on the upper third.
              if (!liquid)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: inner,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: spec.highlight),
                            Colors.white.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.38],
                        ),
                      ),
                    ),
                  ),
                ),
              content,
            ],
          ),
        ),
      ),
    );

    if (blur && !liquid) {
      card = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: spec.blur, sigmaY: spec.blur),
          child: card,
        ),
      );
    }
    return card;
  }
}

LiquidGlassStyle _liquidStyle(GlassSpec spec) => LiquidGlassStyle.regular;

/// Card with the brand gradient (hero surfaces). Text on it is white.
class GradientCard extends StatelessWidget {
  const GradientCard({
    super.key,
    required this.child,
    this.gradient = MomentColors.heroGradient,
    this.padding = const EdgeInsets.all(MomentDims.lg),
    this.onTap,
  });

  final Widget child;
  final Gradient gradient;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MomentDims.cardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: MomentColors.primary.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Bottom sheet container with frosted background and drag handle.
class GlassBottomSheet extends StatelessWidget {
  const GlassBottomSheet({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => GlassBottomSheet(title: title, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const radius = BorderRadius.vertical(top: Radius.circular(28));
    // Real refraction where the engine supports it; otherwise the frosted blur.
    final liquid = LiquidGlassProgram.supported;
    final sheet = Material(
      color: p.surface.withValues(alpha: liquid ? 0.04 : 0.92),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          MomentDims.screenPadding,
          MomentDims.sm,
          MomentDims.screenPadding,
          MomentDims.screenPadding + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.textSecondary.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: MomentDims.md),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: MomentDims.md),
              child,
            ],
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: radius,
      child: liquid
          ? Stack(
              children: [
                const Positioned.fill(
                  child: LiquidGlassLayer(radius: 28, bottomRadius: 0),
                ),
                sheet,
              ],
            )
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: sheet,
            ),
    );
  }
}

/// App-wide background: soft tinted gradient. With [liquid] the Liquid Glass
/// scene (fluid colour, light band, glass discs) is drawn behind [child]; it
/// is a still frame, so it costs no battery.
class MomentBackground extends StatelessWidget {
  const MomentBackground({super.key, required this.child, this.liquid = false});
  final Widget child;
  final bool liquid;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.backgroundTint, p.background, p.background],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: liquid
          ? Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: EventBackground(
                    theme: liquidGlassTheme([
                      MomentColors.primary.toARGB32(),
                      const Color(0xFF7FD6C2).toARGB32(),
                      const Color(0xFFB69CF5).toARGB32(),
                    ]),
                    phase: CountdownPhase.far,
                    profile: MotionProfile.still,
                    scrim: BackgroundScrim.none,
                  ),
                ),
                child,
              ],
            )
          : child,
    );
  }
}
