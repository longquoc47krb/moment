import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/event_theme/event_theme.dart';
import 'background_clock.dart';
import 'sprite_cache.dart';

const _tau = math.pi * 2;

/// `past` shows the calm "memory" state, so for `from` checks it counts as the
/// quietest phase instead of the last one.
int _rank(CountdownPhase p) => p == CountdownPhase.past ? 0 : p.index;

const _confettiColors = <Color>[
  Color(0xFFFFD54F),
  Color(0xFFFF6F91),
  Color(0xFF6EC6FF),
  Color(0xFF9CE37D),
  Color(0xFFFFFFFF),
  Color(0xFFB388FF),
];

class _Particle {
  _Particle(math.Random r)
    : x = r.nextDouble(),
      y = r.nextDouble(),
      size = r.nextDouble(),
      speed = 0.7 + r.nextDouble() * 0.6,
      phase = r.nextDouble() * _tau,
      freq = 0.8 + r.nextDouble() * 0.9,
      spinDir = r.nextBool() ? 1.0 : -1.0,
      color = r.nextInt(_confettiColors.length);
  final double x, y, size, speed, phase, freq, spinDir;
  final int color;
}

class _Pool {
  _Pool(this.spec, int seed)
    : particles = List.generate(
        (spec.count * 2.5).ceil(),
        (i) => _Particle(math.Random(seed * 7919 + i)),
      );
  final ParticleSpec spec;
  final List<_Particle> particles;
}

/// Draws an [EventTheme] for a [CountdownPhase] on a canvas.
///
/// Everything is a pure function of time `t`: positions come from seeded
/// per-particle constants, so a still frame, a golden and the live animation
/// all agree and nothing needs per-frame state.
class ThemePainter extends CustomPainter {
  ThemePainter({
    required this.theme,
    required this.phase,
    required this.density,
    required this.dark,
    this.drawBase = true,
    this.spritesReady = true,
    this.clock,
    this.stillSeconds = 7.3,
  }) : super(repaint: clock) {
    for (var i = 0; i < theme.particles.length; i++) {
      _pools.add(_Pool(theme.particles[i], i + 1));
    }
    if (phase == CountdownPhase.today) {
      _celebration = _Pool(
        const ParticleSpec(
          kind: ParticleKind.fall,
          count: 18,
          minSize: 0.012,
          maxSize: 0.026,
          speed: 0.09,
          sway: 0.03,
          spin: 3,
        ),
        99,
      );
    }
  }

  final EventTheme theme;
  final CountdownPhase phase;
  final double density;
  final bool dark;

  /// false → leave the gradient out (a user photo sits underneath).
  final bool drawBase;

  /// Flips when sprites finish decoding so the first frame repaints.
  final bool spritesReady;
  final BackgroundClock? clock;
  final double stillSeconds;

  final _pools = <_Pool>[];
  _Pool? _celebration;
  final _paint = Paint()..filterQuality = FilterQuality.low;

  double get _t => clock?.seconds ?? stillSeconds;
  double get _intensity => phaseIntensity(phase);

  @override
  bool shouldRepaint(ThemePainter old) =>
      old.theme != theme ||
      old.phase != phase ||
      old.density != density ||
      old.dark != dark ||
      old.drawBase != drawBase ||
      old.spritesReady != spritesReady ||
      old.clock != clock;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = _t;
    final short = math.min(size.width, size.height);
    final saved = canvas.getSaveCount();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    try {
      _paintTheme(canvas, size, short, t);
    } catch (_) {
      // Never leave a card blank: fall back to the default Liquid Glass look.
      canvas.restoreToCount(saved + 1);
      _gradient(canvas, size, t);
      _liquidGlass(canvas, size, short, t);
    }
    _glassOverlay(canvas, size);
    canvas.restoreToCount(saved);
  }

  void _paintTheme(Canvas canvas, Size size, double short, double t) {
    if (drawBase) _gradient(canvas, size, t);
    _ambient(canvas, size, t);
    for (final s in theme.scenes) {
      switch (s) {
        case SceneKind.liquidGlass:
          _liquidGlass(canvas, size, short, t);
        case SceneKind.sunGlow:
          _sunGlow(canvas, size, short, t);
        case SceneKind.bokeh:
          _bokeh(canvas, size, short, t);
        case SceneKind.sea:
          _sea(canvas, size, short, t);
        case SceneKind.clouds:
          _clouds(canvas, size, short, t);
        case SceneKind.branch:
          _branch(canvas, size, short, t);
        case SceneKind.flag:
          _flag(canvas, size, short, t);
        default:
          break;
      }
    }
    for (final pool in _pools) {
      _particles(canvas, size, short, t, pool);
    }
    if (_celebration != null) {
      _particles(canvas, size, short, t, _celebration!);
    }
    for (final o in theme.objects) {
      if (_rank(phase) >= _rank(o.from)) _object(canvas, size, short, t, o);
    }
    for (final s in theme.scenes) {
      switch (s) {
        case SceneKind.plane:
          _plane(canvas, size, short, t);
        case SceneKind.fireworks:
          _fireworks(canvas, size, short, t);
        case SceneKind.treeLights:
          _treeLights(canvas, size, short, t);
        default:
          break;
      }
    }
    if (phase == CountdownPhase.past) {
      // Memory state: softly faded, no urgency.
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0x22000000),
      );
    }
  }

  /// Top-most glass layer shared by every theme: a soft light falling from
  /// the top edge, like a pane of glass over the scene.
  void _glassOverlay(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset(0, 0) & Size(size.width, size.height * 0.45),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height * 0.45),
          [
            Colors.white.withValues(alpha: dark ? 0.06 : 0.13),
            Colors.white.withValues(alpha: 0),
          ],
        ),
    );
  }

  /// Fluid gradient blobs, a slow refraction band, floating glass discs and
  /// tiny lights — the default theme, no event illustration.
  void _liquidGlass(Canvas canvas, Size size, double short, double t) {
    final raw = dark ? theme.dark : theme.light;
    final cols = [
      for (final c in raw)
        Color.lerp(Color(c), Colors.white, dark ? 0.12 : 0.3)!,
    ];
    final big = math.max(size.width, size.height);
    for (var i = 0; i < 3; i++) {
      final c = Offset(
        size.width * (0.5 + 0.4 * math.sin(t * 0.11 + i * 2.1)),
        size.height * (0.5 + 0.38 * math.cos(t * 0.09 + i * 1.7)),
      );
      final r = big * (0.5 + 0.1 * i);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = ui.Gradient.radial(c, r, [
            cols[i % cols.length].withValues(alpha: dark ? 0.32 : 0.5),
            cols[i % cols.length].withValues(alpha: 0),
          ]),
      );
    }
    // Light refraction: a pale band drifting across the glass.
    final x = size.width * (((t * 0.03) % 1.7) - 0.35);
    canvas.save();
    canvas.translate(x, size.height / 2);
    canvas.rotate(-0.38);
    final bandW = size.width * 0.22;
    final band = Rect.fromCenter(
      center: Offset.zero,
      width: bandW,
      height: big * 2,
    );
    canvas.drawRect(
      band,
      Paint()
        ..shader = ui.Gradient.linear(
          band.centerLeft,
          band.centerRight,
          [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: dark ? 0.07 : 0.16),
            Colors.white.withValues(alpha: 0),
          ],
          const [0.0, 0.5, 1.0],
        ),
    );
    canvas.restore();
    // Floating glass discs with a rim and a highlight.
    final discs = (4 * math.max(density, 0.6)).round().clamp(3, 6);
    for (var i = 0; i < discs; i++) {
      final r = math.Random(900 + i);
      final radius = short * (0.07 + r.nextDouble() * 0.1);
      final c = Offset(
        size.width * (0.1 + r.nextDouble() * 0.85),
        size.height * (0.15 + r.nextDouble() * 0.7) +
            math.sin(t * 0.5 + i * 1.9) * short * 0.03,
      );
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(
            c - Offset(radius * 0.3, radius * 0.3),
            radius * 1.2,
            [
              Colors.white.withValues(alpha: dark ? 0.1 : 0.2),
              Colors.white.withValues(alpha: dark ? 0.02 : 0.05),
            ],
          ),
      );
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: dark ? 0.16 : 0.3),
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius * 0.78),
        math.pi * 1.05,
        math.pi * 0.35,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: dark ? 0.3 : 0.55),
      );
    }
    // Tiny drifting lights.
    final dots = (14 * density * _intensity).round().clamp(4, 30);
    for (var i = 0; i < dots; i++) {
      final r = math.Random(1200 + i);
      final p = (r.nextDouble() + t * (0.01 + r.nextDouble() * 0.015)) % 1.0;
      final a =
          (0.2 + 0.35 * (0.5 + 0.5 * math.sin(t * 1.2 + i))) * (dark ? 0.8 : 1);
      canvas.drawCircle(
        Offset(size.width * r.nextDouble(), size.height * (1.05 - p * 1.1)),
        1.1 + r.nextDouble() * 1.6,
        Paint()..color = Colors.white.withValues(alpha: a),
      );
    }
  }

  // ------------------------------------------------------------ base layers

  void _gradient(Canvas canvas, Size size, double t) {
    final colors = [for (final c in dark ? theme.dark : theme.light) Color(c)];
    final drift = 0.25 * math.sin(t * 0.2);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width * (0.0 + drift * 0.2), 0),
          Offset(size.width * (1.0 - drift * 0.2), size.height),
          colors.length == 1 ? [colors.first, colors.first] : colors,
          colors.length <= 2
              ? null
              : [
                  for (var i = 0; i < colors.length; i++)
                    i / (colors.length - 1),
                ],
        ),
    );
  }

  /// A slow moving soft light, present on every theme.
  void _ambient(Canvas canvas, Size size, double t) {
    final c = Offset(
      size.width * (0.5 + 0.4 * math.sin(t * 0.13)),
      size.height * (0.35 + 0.15 * math.sin(t * 0.17 + 1)),
    );
    final r = math.max(size.width, size.height) * 0.7;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(c, r, [
          Colors.white.withValues(alpha: dark ? 0.07 : 0.16),
          Colors.white.withValues(alpha: 0),
        ]),
    );
  }

  void _sunGlow(Canvas canvas, Size size, double short, double t) {
    final c = Offset(size.width * 0.14, size.height * 0.16);
    final a = (0.30 + 0.07 * math.sin(t * 0.7)) * (dark ? 0.6 : 1);
    canvas.drawCircle(
      c,
      short * 0.9,
      Paint()
        ..shader = ui.Gradient.radial(c, short * 0.9, [
          const Color(0xFFFFF3C4).withValues(alpha: a),
          const Color(0xFFFFF3C4).withValues(alpha: 0),
        ]),
    );
  }

  void _bokeh(Canvas canvas, Size size, double short, double t) {
    final n = (9 * density * _intensity).round().clamp(3, 20);
    for (var i = 0; i < n; i++) {
      final r = math.Random(500 + i);
      final radius = short * (0.04 + r.nextDouble() * 0.09);
      final speed = 0.012 + r.nextDouble() * 0.02;
      final p = (r.nextDouble() + t * speed) % 1.0;
      final x = size.width * (r.nextDouble() + 0.03 * math.sin(t * 0.3 + i));
      final y = size.height * (1.15 - p * 1.3);
      final a = (0.10 + 0.08 * math.sin(t * 0.8 + i * 1.7)) * (dark ? 0.8 : 1);
      canvas.drawCircle(
        Offset(x % size.width, y),
        radius,
        Paint()
          ..color = (i.isEven ? Colors.white : const Color(0xFFFFE0F0))
              .withValues(alpha: a.clamp(0.02, 0.25)),
      );
    }
  }

  void _clouds(Canvas canvas, Size size, double short, double t) {
    // Three parallax layers: far ones are small, pale and slow.
    for (var layer = 0; layer < 3; layer++) {
      final scale = 0.7 + layer * 0.45;
      final speed = 0.006 + layer * 0.007;
      final alpha = (0.18 + layer * 0.09) * (dark ? 0.6 : 1);
      for (var i = 0; i < 3; i++) {
        final r = math.Random(layer * 31 + i);
        final span = 1.5;
        final x = ((r.nextDouble() * span + t * speed) % span - 0.25);
        final y = 0.12 + layer * 0.28 + r.nextDouble() * 0.12;
        _cloud(
          canvas,
          Offset(x * size.width, y * size.height),
          short * 0.085 * scale,
          alpha,
        );
      }
    }
  }

  void _cloud(Canvas canvas, Offset c, double u, double alpha) {
    final p = Paint()..color = Colors.white.withValues(alpha: alpha);
    canvas.drawCircle(c + Offset(-u * 0.9, 0), u * 0.6, p);
    canvas.drawCircle(c + Offset(0, -u * 0.35), u * 0.85, p);
    canvas.drawCircle(c + Offset(u * 0.95, 0), u * 0.65, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(0, u * 0.2),
          width: u * 3,
          height: u * 0.8,
        ),
        Radius.circular(u * 0.4),
      ),
      p,
    );
  }

  // ---------------------------------------------------------------- sprites

  void _sprite(
    Canvas canvas,
    String stem,
    Offset c,
    double width,
    double angle,
    double alpha,
  ) {
    final img = SpriteCache.instance[stem];
    if (img == null || alpha <= 0.01) return;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (angle != 0) canvas.rotate(angle);
    _paint.color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0));
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: width, height: width),
      _paint,
    );
    canvas.restore();
  }

  void _object(Canvas canvas, Size size, double short, double t, ObjectSpec o) {
    final w = o.size * short;
    final ph = t * _tau / o.period + o.phaseShift;
    final c = Offset(
      o.x * size.width,
      o.y * size.height + math.sin(ph) * o.bob * size.height,
    );
    if (o.glow) {
      final flick = 0.7 + 0.3 * math.sin(t * 9 + math.sin(t * 13));
      final gc = c + Offset(0, -w * 0.32);
      canvas.drawCircle(
        gc,
        w * 0.9,
        Paint()
          ..shader = ui.Gradient.radial(gc, w * 0.9, [
            const Color(0xFFFFC857).withValues(alpha: 0.38 * flick),
            const Color(0xFFFFC857).withValues(alpha: 0),
          ]),
      );
    }
    _sprite(canvas, o.sprite, c, w, math.sin(ph * 0.9) * o.tilt, 1);
  }

  void _particles(
    Canvas canvas,
    Size size,
    double short,
    double t,
    _Pool pool,
  ) {
    final s = pool.spec;
    if (_rank(phase) < _rank(s.from)) return;
    final n = math.min(
      pool.particles.length,
      (s.count * density * _intensity).round(),
    );
    for (var i = 0; i < n; i++) {
      final p = pool.particles[i];
      final px = _lerp(s.minSize, s.maxSize, p.size) * short;
      double x, y, alpha = s.alpha, scale = 1;
      switch (s.kind) {
        case ParticleKind.fall:
          y =
              size.height *
              (-0.1 + ((p.y + t * s.speed * p.speed) % 1.0) * 1.2);
          x = size.width * (p.x + s.sway * math.sin(t * p.freq + p.phase));
        case ParticleKind.rise:
          y = size.height * (1.1 - ((p.y + t * s.speed * p.speed) % 1.0) * 1.2);
          x = size.width * (p.x + s.sway * math.sin(t * p.freq + p.phase));
        case ParticleKind.float:
          x = size.width * (-0.1 + ((p.x + t * s.speed * p.speed) % 1.0) * 1.2);
          y =
              size.height *
              (0.1 + p.y * 0.7 + s.sway * 0.4 * math.sin(t * p.freq + p.phase));
        case ParticleKind.twinkle:
          x = size.width * p.x;
          y = size.height * p.y;
          final k = 0.5 + 0.5 * math.sin(t * (1.2 + p.freq) + p.phase);
          alpha = s.alpha * k;
          scale = 0.6 + 0.4 * k;
      }
      final angle = s.spin * t * p.spinDir + p.phase;
      if (s.sprite == null) {
        _confetti(canvas, Offset(x % size.width, y), px, angle, p, t);
      } else {
        _sprite(
          canvas,
          s.sprite!,
          Offset(x, y),
          px * scale,
          s.kind == ParticleKind.twinkle ? 0 : angle,
          alpha,
        );
      }
    }
  }

  void _confetti(
    Canvas canvas,
    Offset c,
    double w,
    double angle,
    _Particle p,
    double t,
  ) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    // Flipping gives the paper-in-the-air look without any 3D.
    canvas.scale(1, math.cos(t * 4 * p.freq + p.phase).abs() * 0.8 + 0.2);
    _paint.color = _confettiColors[p.color].withValues(alpha: 0.95);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: w, height: w * 0.55),
      _paint,
    );
    canvas.restore();
  }

  // ------------------------------------------------------------ scene pieces

  /// Horizon band: pale sea, slow ripples and far islands (slowest layer).
  void _sea(Canvas canvas, Size size, double short, double t) {
    final h = size.height;
    final w = size.width;
    final horizon = h * 0.82;
    final k = dark ? 0.55 : 1.0;
    canvas.drawRect(
      Rect.fromLTRB(0, horizon, w, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, horizon), Offset(0, h), [
          const Color(0xFF4FC3D9).withValues(alpha: 0.55 * k),
          const Color(0xFF1F6FB5).withValues(alpha: 0.7 * k),
        ]),
    );
    // Islands: two humps drifting at ~1/6 of the cloud speed, wrapping offscreen.
    for (var i = 0; i < 2; i++) {
      final iw = short * (0.32 + i * 0.12);
      final span = w + iw * 2;
      final x = ((i * 0.55 + t * 0.0025) % 1.0) * span - iw;
      final path = Path()
        ..moveTo(x, horizon + 1)
        ..quadraticBezierTo(
          x + iw * 0.3,
          horizon - iw * 0.2,
          x + iw * 0.55,
          horizon - iw * 0.09,
        )
        ..quadraticBezierTo(
          x + iw * 0.8,
          horizon - iw * 0.16,
          x + iw,
          horizon + 1,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = const Color(0xFF2E7D8C).withValues(alpha: 0.45 * k),
      );
    }
    // Ripples: thin lines whose phase slides, a few per band, no allocation of images.
    final rp = Paint()
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < 3; row++) {
      final y = horizon + (h - horizon) * (0.25 + row * 0.28);
      rp.color = Colors.white.withValues(alpha: (0.30 - row * 0.07) * k);
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= w; x += w / 14) {
        path.lineTo(
          x,
          y + math.sin(x / short * 7 + t * (0.6 + row * 0.15) + row) * 1.6,
        );
      }
      canvas.drawPath(path, rp);
    }
    // Sun glint on the water.
    canvas.drawRect(
      Rect.fromLTRB(w * 0.72, horizon, w * 0.98, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, horizon), Offset(0, h), [
          Colors.white.withValues(alpha: 0.22 * k),
          Colors.white.withValues(alpha: 0),
        ]),
    );
  }

  /// Side-profile airliner flying left to right at constant altitude, entering
  /// and leaving fully off-screen so the loop has no visible reset.
  void _plane(Canvas canvas, Size size, double short, double t) {
    final pw = math.min(short * 0.4, size.width * 0.36);
    const period = 26.0;
    final prog = (t / period + 0.2) % 1.0;
    final x = -pw * 1.3 + prog * (size.width + pw * 2.6);
    final y = size.height * 0.095 + math.sin(t * 0.9) * pw * 0.012;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(math.sin(t * 0.7) * 0.006); // subtle sway, stays side-on
    _drawAirliner(canvas, pw);
    canvas.restore();
  }

  void _drawAirliner(Canvas canvas, double L) {
    final u = L / 100; // 100 units from tail (-60) to nose (+40)
    Offset p(double px, double py) => Offset(px * u, py * u);
    // Contrail behind the tail.
    final tailPt = p(-62, 0);
    canvas.drawLine(
      tailPt,
      tailPt + Offset(-L * 1.6, 0),
      Paint()
        ..strokeWidth = math.max(2.0, u * 3.2)
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(tailPt, tailPt + Offset(-L * 1.6, 0), [
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0),
        ]),
    );
    final white = Paint()..color = const Color(0xFFF7FAFF);
    final shade = Paint()..color = const Color(0xFFC9D7EA);
    final accent = Paint()..color = const Color(0xFF2F7DF0);
    // Far-side wing hint (behind the body).
    canvas.drawPath(
      Path()
        ..moveTo(p(-8, 4).dx, p(-8, 4).dy)
        ..lineTo(p(-30, 18).dx, p(-30, 18).dy)
        ..lineTo(p(-22, 18).dx, p(-22, 18).dy)
        ..lineTo(p(6, 4).dx, p(6, 4).dy)
        ..close(),
      shade,
    );
    // Vertical tail fin.
    canvas.drawPath(
      Path()
        ..moveTo(p(-44, -4).dx, p(-44, -4).dy)
        ..lineTo(p(-62, -28).dx, p(-62, -28).dy)
        ..lineTo(p(-52, -28).dx, p(-52, -28).dy)
        ..lineTo(p(-30, -4).dx, p(-30, -4).dy)
        ..close(),
      accent,
    );
    // Horizontal stabiliser.
    canvas.drawPath(
      Path()
        ..moveTo(p(-48, 2).dx, p(-48, 2).dy)
        ..lineTo(p(-62, 8).dx, p(-62, 8).dy)
        ..lineTo(p(-52, 8).dx, p(-52, 8).dy)
        ..lineTo(p(-34, 3).dx, p(-34, 3).dy)
        ..close(),
      shade,
    );
    // Fuselage: long capsule, tapered tail, rounded nose.
    final body = Path()
      ..moveTo(p(-62, -3).dx, p(-62, -3).dy)
      ..quadraticBezierTo(
        p(-50, -11).dx,
        p(-50, -11).dy,
        p(-30, -11).dx,
        p(-30, -11).dy,
      )
      ..lineTo(p(22, -11).dx, p(22, -11).dy)
      ..quadraticBezierTo(
        p(42, -10).dx,
        p(42, -10).dy,
        p(42, 1).dx,
        p(42, 1).dy,
      )
      ..quadraticBezierTo(
        p(40, 11).dx,
        p(40, 11).dy,
        p(20, 11).dx,
        p(20, 11).dy,
      )
      ..lineTo(p(-32, 11).dx, p(-32, 11).dy)
      ..quadraticBezierTo(
        p(-52, 9).dx,
        p(-52, 9).dy,
        p(-62, 3).dx,
        p(-62, 3).dy,
      )
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          p(0, -11),
          p(0, 11),
          const [Color(0xFFFFFFFF), Color(0xFFE3ECF8), Color(0xFFB9CAE3)],
          const [0, 0.6, 1],
        ),
    );
    // Blue cheat line along the belly.
    canvas.drawRect(Rect.fromPoints(p(-48, 4), p(36, 6.2)), accent);
    // Cockpit + passenger windows.
    final win = Paint()..color = const Color(0xFF27456E);
    canvas.drawPath(
      Path()
        ..moveTo(p(30, -6).dx, p(30, -6).dy)
        ..lineTo(p(38, -6).dx, p(38, -6).dy)
        ..quadraticBezierTo(
          p(40, -3).dx,
          p(40, -3).dy,
          p(38, -1.5).dx,
          p(38, -1.5).dy,
        )
        ..lineTo(p(30, -1.5).dx, p(30, -1.5).dy)
        ..close(),
      win,
    );
    for (var i = 0; i < 14; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: p(-40 + i * 4.6, -3),
            width: 2.4 * u,
            height: 3.2 * u,
          ),
          Radius.circular(u),
        ),
        win,
      );
    }
    // Near wing, swept back, with engine nacelle beneath.
    canvas.drawPath(
      Path()
        ..moveTo(p(-4, 4).dx, p(-4, 4).dy)
        ..lineTo(p(-32, 24).dx, p(-32, 24).dy)
        ..lineTo(p(-22, 24).dx, p(-22, 24).dy)
        ..lineTo(p(14, 5).dx, p(14, 5).dy)
        ..close(),
      white,
    );
    canvas.drawPath(
      Path()
        ..moveTo(p(-4, 4).dx, p(-4, 4).dy)
        ..lineTo(p(-32, 24).dx, p(-32, 24).dy)
        ..lineTo(p(-29, 24).dx, p(-29, 24).dy)
        ..lineTo(p(0, 5).dx, p(0, 5).dy)
        ..close(),
      shade,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p(-6, 15), width: 17 * u, height: 7.5 * u),
        Radius.circular(3.6 * u),
      ),
      Paint()..color = const Color(0xFFD5DFEE),
    );
    canvas.drawCircle(
      p(2.6, 15),
      3.1 * u,
      Paint()..color = const Color(0xFF6C7F9E),
    );
    // Light sweep on the fuselage.
    canvas.drawRect(
      Rect.fromPoints(p(-20, -11), p(-8, 0)),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  void _flag(Canvas canvas, Size size, double short, double t) {
    final fw = short * 0.42;
    final fh = fw * 2 / 3;
    final origin = Offset(size.width - fw - short * 0.1, short * 0.12);
    const strips = 22;
    double wave(double u) =>
        math.sin(u * _tau * 0.9 - t * 3.2) * fh * 0.06 * (0.25 + u);
    final top = <Offset>[], bottom = <Offset>[];
    for (var i = 0; i <= strips; i++) {
      final u = i / strips;
      final dy = wave(u);
      top.add(origin + Offset(u * fw, dy));
      bottom.add(origin + Offset(u * fw, fh + dy));
    }
    final path = Path()..moveTo(top.first.dx, top.first.dy);
    for (final p in top.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    for (final p in bottom.reversed) {
      path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawLine(
      origin + Offset(0, -short * 0.04),
      origin + Offset(0, fh * 2.2),
      Paint()
        ..color = const Color(0xFFEFE3C2)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawShadow(path, Colors.black, 3, true);
    canvas.drawPath(path, Paint()..color = const Color(0xFFDA251D));
    // Five-point star centred on the flag, bent by the same wave.
    final star = Path();
    final centre = Offset(fw / 2, fh / 2);
    final rad = fh * 0.3;
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? rad : rad * 0.382;
      final u = (centre.dx + math.cos(a) * rr) / fw;
      final pt =
          origin +
          Offset(
            centre.dx + math.cos(a) * rr,
            centre.dy + math.sin(a) * rr + wave(u),
          );
      i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFDD00));
  }

  void _branch(Canvas canvas, Size size, double full, double t) {
    // Blossoms stay card-sized on tall headers.
    final short = math.min(full, 200.0);
    // An apricot (mai) branch entering from the top-right corner.
    final anchor = Offset(size.width + 4, -4);
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(0.02 * math.sin(t * 0.8));
    canvas.translate(-anchor.dx, -anchor.dy);
    final end = Offset(size.width * 0.5, size.height * 0.2);
    final ctrl = Offset(size.width * 0.78, size.height * 0.02);
    final path = Path()
      ..moveTo(anchor.dx, anchor.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(2.5, short * 0.025)
        ..color = const Color(0xFF5D3A1A),
    );
    final n = math.max(3, (7 * math.max(density, 0.6)).round());
    for (var i = 0; i < n; i++) {
      final u = 0.25 + 0.75 * i / (n - 1);
      final mt = 1 - u;
      final p = Offset(
        mt * mt * anchor.dx + 2 * mt * u * ctrl.dx + u * u * end.dx,
        mt * mt * anchor.dy + 2 * mt * u * ctrl.dy + u * u * end.dy,
      );
      final bob = math.sin(t * 1.1 + i) * 1.5;
      _mai(
        canvas,
        p + Offset(0, short * 0.04 + bob),
        short * (0.035 + 0.01 * (i % 3)),
        t + i,
      );
    }
    canvas.restore();
  }

  void _mai(Canvas canvas, Offset c, double r, double seed) {
    final petal = Paint()..color = const Color(0xFFFFD43B);
    for (var k = 0; k < 5; k++) {
      final a = k * _tau / 5 + seed * 0.05;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.7,
        r * 0.55,
        petal,
      );
    }
    canvas.drawCircle(c, r * 0.35, Paint()..color = const Color(0xFFE08A00));
  }

  void _fireworks(Canvas canvas, Size size, double short, double t) {
    final base =
        phase.index >= CountdownPhase.imminent.index &&
            phase != CountdownPhase.past
        ? 3
        : phase == CountdownPhase.soon
        ? 2
        : 1;
    final n = math.max(1, (base * math.max(density, 0.6)).round());
    const period = 4.2;
    for (var k = 0; k < n; k++) {
      final shifted = t + k * 1.55;
      final cycle = (shifted / period).floor();
      final local = (shifted % period) / period;
      if (local > 0.72) continue;
      final r = math.Random(cycle * 13 + k * 101);
      final c = Offset(
        size.width * (0.55 + r.nextDouble() * 0.4),
        size.height * (0.12 + r.nextDouble() * 0.38),
      );
      final k1 = local / 0.72;
      final ease = 1 - math.pow(1 - k1, 3).toDouble();
      final radius = short * 0.3 * ease;
      final alpha = (1 - k1 * k1).clamp(0.0, 1.0);
      final color = _confettiColors[r.nextInt(3)];
      const rays = 14;
      for (var i = 0; i < rays; i++) {
        final a = i * _tau / rays + r.nextDouble() * 0.1;
        for (var d = 0; d < 3; d++) {
          final rr = radius * (1 - d * 0.14);
          canvas.drawCircle(
            c + Offset(math.cos(a), math.sin(a) + 0.35 * k1) * rr,
            (2.4 - d * 0.6) * (1 - 0.4 * k1),
            Paint()..color = color.withValues(alpha: alpha * (1 - d * 0.28)),
          );
        }
      }
    }
  }

  void _treeLights(Canvas canvas, Size size, double short, double t) {
    final tree = theme.objects.where((o) => o.sprite == 'christmas_tree');
    if (tree.isEmpty) return;
    final o = tree.first;
    final s = o.size * short;
    final c = Offset(o.x * size.width, o.y * size.height);
    const palette = [
      Color(0xFFFF5252),
      Color(0xFFFFD54F),
      Color(0xFF64B5F6),
      Color(0xFFFFFFFF),
    ];
    var i = 0;
    for (var row = 0; row < 4; row++) {
      final half = s * 0.36 * (row + 1) / 4;
      final y = c.dy - s * 0.3 + row * s * 0.19;
      for (var j = 0; j < 3; j++) {
        final x = c.dx + (j - 1) * half * 0.8 + ((row + j).isEven ? 3 : -3);
        final k = 0.5 + 0.5 * math.sin(t * 2.4 + i * 1.3);
        final col = palette[i % palette.length];
        canvas.drawCircle(
          Offset(x, y),
          s * 0.05,
          Paint()
            ..color = col.withValues(alpha: 0.35 * k)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(
          Offset(x, y),
          s * 0.018,
          Paint()..color = col.withValues(alpha: 0.4 + 0.6 * k),
        );
        i++;
      }
    }
  }
}

double _lerp(double a, double b, double t) => a + (b - a) * t;
