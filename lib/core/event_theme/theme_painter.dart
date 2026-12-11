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
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (drawBase) _gradient(canvas, size, t);
    _ambient(canvas, size, t);
    for (final s in theme.scenes) {
      switch (s) {
        case SceneKind.sunGlow:
          _sunGlow(canvas, size, short, t);
        case SceneKind.bokeh:
          _bokeh(canvas, size, short, t);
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
    canvas.restore();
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

  void _plane(Canvas canvas, Size size, double short, double t) {
    final prog = (t / 16 + 0.25) % 1.0;
    final x = size.width * (-0.15 + prog * 1.3);
    final y = size.height * (0.62 - prog * 0.3);
    final w = short * 0.2;
    final tail = Offset(x - w * 1.6, y + w * 0.5);
    canvas.drawLine(
      tail,
      Offset(x - w * 0.3, y + w * 0.1),
      Paint()
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(tail, Offset(x, y), [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.7),
        ]),
    );
    _sprite(canvas, 'airplane', Offset(x, y), w, -0.1, 1);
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
