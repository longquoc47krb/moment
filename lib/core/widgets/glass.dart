import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/event_theme/event_theme.dart';
import '../event_theme/background_clock.dart';
import '../event_theme/event_theme_providers.dart';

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
    this.veil,
  });

  /// Dark wash under real glass, for legibility (ignored without real glass,
  /// which already has a fill).
  final Color? veil;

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
        ? BoxDecoration(color: veil, borderRadius: inner)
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
          colors: dark
              ? [
                  Color.lerp(
                    MomentColors.cyan,
                    Colors.white,
                    0.5,
                  )!.withValues(alpha: spec.borderTop),
                  MomentColors.garnet.withValues(alpha: 0.55),
                ]
              : [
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

/// App-wide Aurora Blaugrana background: Deep Blau into Midnight Navy with
/// drifting blue, violet and garnet light ribbons and a few particles. The light drifts
/// slowly ("dynamic" motion) unless animation is off, the system asks for
/// reduced motion or power saving is on; then one still frame is painted.
class MomentBackground extends ConsumerStatefulWidget {
  const MomentBackground({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<MomentBackground> createState() => _MomentBackgroundState();
}

class _MomentBackgroundState extends ConsumerState<MomentBackground> {
  static const _fps = 15;
  final _clock = BackgroundClock.instance;
  bool _acquired = false;

  void _sync(bool animate) {
    if (animate == _acquired) return;
    _acquired = animate;
    animate ? _clock.acquire(_fps) : _clock.release(_fps);
  }

  @override
  void dispose() {
    if (_acquired) _clock.release(_fps);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final profile = MotionProfile.resolve(
      enabled: ref.watch(animationsEnabledProvider),
      level: ref.watch(motionLevelProvider),
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      powerSave: ref.watch(powerSaveProvider),
    );
    final animate = profile.animate && TickerMode.valuesOf(context).enabled;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync(animate);
    });
    return CustomPaint(
      painter: _AuroraPainter(
        dark: dark,
        base: context.palette.background,
        clock: animate ? _clock : null,
      ),
      child: widget.child,
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({required this.dark, required this.base, this.clock})
    : super(repaint: clock);
  final bool dark;
  final Color base;
  final BackgroundClock? clock;

  static const _violet = Color(0xFF6A2A9A);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Dark navy base (Deep Blau into Midnight) keeps text readable.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [base, MomentColors.midnight]
              : [base, const Color(0xFFE9ECFB)],
        ).createShader(rect),
    );
    final t = clock?.seconds ?? 0;
    final w = size.width, h = size.height;
    const glow = MomentAurora.glow;

    // A ribbon is a soft ellipse of light, rotated and slowly drifting.
    void ribbon(
      double x,
      double y,
      double rx,
      double ry,
      double angle,
      Color color,
      double alpha,
      int i,
    ) {
      final dx = math.sin(t * 0.10 + i * 1.9) * w * 0.08;
      final dy = math.cos(t * 0.08 + i * 2.3) * h * 0.03;
      final sway = math.sin(t * 0.06 + i) * 0.12;
      canvas.save();
      canvas.translate(w * x + dx, h * y + dy);
      canvas.rotate(angle + sway);
      canvas.scale(1, ry / rx);
      canvas.drawCircle(
        Offset.zero,
        rx,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: (alpha * glow).clamp(0, 1)),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: rx)),
      );
      canvas.restore();
    }

    final r = size.longestSide;
    if (dark) {
      ribbon(
        0.12,
        0.10,
        r * 0.60,
        r * 0.17,
        -0.45,
        MomentColors.electric,
        1.5,
        0,
      );
      ribbon(0.85, 0.30, r * 0.55, r * 0.14, 0.50, _violet, 1.4, 1);
      ribbon(0.20, 0.62, r * 0.55, r * 0.13, 0.40, MomentColors.garnet, 1.3, 2);
      ribbon(0.90, 0.92, r * 0.50, r * 0.12, -0.40, MomentColors.pink, 0.7, 3);
    } else {
      ribbon(
        0.12,
        0.08,
        r * 0.60,
        r * 0.16,
        -0.45,
        MomentColors.electric,
        0.55,
        0,
      );
      ribbon(0.88, 0.30, r * 0.55, r * 0.14, 0.50, _violet, 0.45, 1);
      ribbon(0.15, 0.70, r * 0.55, r * 0.13, 0.40, MomentColors.pink, 0.4, 2);
    }

    // A few floating particles, only while the light is moving.
    if (clock != null && dark) {
      final p = Paint();
      for (var i = 0; i < 10; i++) {
        final rnd = math.Random(70 + i);
        final x = (rnd.nextDouble() + t * 0.004 * (0.5 + rnd.nextDouble())) % 1;
        final y = (rnd.nextDouble() - t * 0.006 * (0.5 + rnd.nextDouble())) % 1;
        final tw = 0.5 + 0.5 * math.sin(t * 0.6 + i);
        p.color = MomentColors.cyan.withValues(alpha: 0.10 + 0.22 * tw);
        canvas.drawCircle(
          Offset(x * w, y * h),
          1.2 + rnd.nextDouble() * 1.4,
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.dark != dark || old.base != base || old.clock != clock;
}
