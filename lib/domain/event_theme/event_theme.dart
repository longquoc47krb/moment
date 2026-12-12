import 'dart:convert';

import '../queries.dart' show foldVietnamese;

/// How lively the animated backgrounds are (user setting).
enum MotionLevel { low, medium, high }

MotionLevel? motionLevelFromName(String? name) =>
    MotionLevel.values.asNameMap()[name];

/// Where a countdown is in its life; drives how rich the effects are.
enum CountdownPhase { far, near, soon, imminent, today, past }

/// Classifies [target] relative to [now].
///  * far      — more than 30 days away
///  * near     — 7–30 days
///  * soon     — 1–6 days
///  * imminent — less than 24 hours, not yet the day itself
///  * today    — the day of the event (celebration)
///  * past     — after the event day (memory state, never a negative count)
CountdownPhase phaseFor(DateTime target, DateTime now) {
  final sameDay =
      target.year == now.year &&
      target.month == now.month &&
      target.day == now.day;
  if (sameDay) return CountdownPhase.today;
  if (now.isAfter(target)) return CountdownPhase.past;
  final remaining = target.difference(now);
  if (remaining < const Duration(hours: 24)) return CountdownPhase.imminent;
  if (remaining < const Duration(days: 7)) return CountdownPhase.soon;
  if (remaining <= const Duration(days: 30)) return CountdownPhase.near;
  return CountdownPhase.far;
}

/// Multiplier applied to particle counts and object prominence.
double phaseIntensity(CountdownPhase p) => switch (p) {
  CountdownPhase.far => 0.45,
  CountdownPhase.near => 0.7,
  CountdownPhase.soon => 1.0,
  CountdownPhase.imminent => 1.25,
  CountdownPhase.today => 1.6,
  CountdownPhase.past => 0.3,
};

/// Whole-effect profile derived from settings and the platform.
class MotionProfile {
  const MotionProfile({
    required this.animate,
    required this.density,
    required this.fps,
  });

  /// false → render one still frame (no ticker, no battery use).
  final bool animate;

  /// Particle count multiplier.
  final double density;
  final int fps;

  static const still = MotionProfile(animate: false, density: 0.7, fps: 1);

  /// Combines the user's choices with system accessibility/battery state.
  factory MotionProfile.resolve({
    required bool enabled,
    required MotionLevel level,
    required bool reduceMotion,
    required bool powerSave,
  }) {
    if (!enabled || reduceMotion) return still;
    final effective = powerSave ? MotionLevel.low : level;
    return switch (effective) {
      MotionLevel.low => const MotionProfile(
        animate: true,
        density: 0.45,
        fps: 20,
      ),
      MotionLevel.medium => const MotionProfile(
        animate: true,
        density: 1.0,
        fps: 30,
      ),
      MotionLevel.high => const MotionProfile(
        animate: true,
        density: 1.5,
        fps: 30,
      ),
    };
  }
}

enum ParticleKind { fall, rise, float, twinkle }

/// A population of small moving things (petals, snow, balloons…).
class ParticleSpec {
  const ParticleSpec({
    required this.kind,
    required this.count,
    this.sprite,
    this.minSize = 0.04,
    this.maxSize = 0.08,
    this.speed = 0.06,
    this.sway = 0.04,
    this.spin = 0.0,
    this.alpha = 0.9,
    this.from = CountdownPhase.far,
  });

  /// Asset stem in `assets/emoji/`, or null for procedural confetti.
  final String? sprite;
  final ParticleKind kind;
  final int count;

  /// Sizes as a fraction of the shorter side of the canvas.
  final double minSize, maxSize;

  /// Vertical travel in canvas heights per second.
  final double speed;

  /// Horizontal sway amplitude as a fraction of the width.
  final double sway;

  /// Rotation in radians per second.
  final double spin;
  final double alpha;

  /// First phase in which the population appears.
  final CountdownPhase from;
}

/// A single decorative sprite that bobs gently in place.
class ObjectSpec {
  const ObjectSpec({
    required this.sprite,
    required this.x,
    required this.y,
    required this.size,
    this.bob = 0.012,
    this.period = 3.5,
    this.tilt = 0.06,
    this.glow = false,
    this.from = CountdownPhase.far,
    this.phaseShift = 0,
  });

  final String sprite;

  /// Centre as a fraction of the canvas.
  final double x, y;

  /// Width as a fraction of the shorter side.
  final double size;
  final double bob;
  final double period;
  final double tilt;

  /// Warm flickering glow (candles).
  final bool glow;
  final CountdownPhase from;
  final double phaseShift;
}

/// Procedurally drawn environment layers.
enum SceneKind {
  /// Horizon with drifting islands and a gently rippling sea.
  sea,
  clouds,
  plane,
  flag,
  branch,
  fireworks,
  bokeh,
  sunGlow,
  treeLights,
}

class EventTheme {
  const EventTheme({
    required this.id,
    required this.name,
    required this.description,
    required this.previewSprite,
    required this.light,
    required this.dark,
    this.particles = const [],
    this.objects = const [],
    this.scenes = const {},
  });

  final String id;
  final String name;
  final String description;
  final String previewSprite;

  /// Background gradients as ARGB ints, for light and dark mode.
  final List<int> light;
  final List<int> dark;
  final List<ParticleSpec> particles;
  final List<ObjectSpec> objects;
  final Set<SceneKind> scenes;

  /// Every sprite this theme draws.
  Set<String> get sprites => {
    previewSprite,
    for (final p in particles)
      if (p.sprite != null) p.sprite!,
    for (final o in objects) o.sprite,
  };

  EventTheme copyWith({
    List<int>? light,
    List<int>? dark,
    List<ParticleSpec>? particles,
    List<ObjectSpec>? objects,
    Set<SceneKind>? scenes,
    String? id,
    String? name,
  }) => EventTheme(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description,
    previewSprite: previewSprite,
    light: light ?? this.light,
    dark: dark ?? this.dark,
    particles: particles ?? this.particles,
    objects: objects ?? this.objects,
    scenes: scenes ?? this.scenes,
  );
}

// ---------------------------------------------------------------- registry

/// Ids with special meaning in storage and settings.
const themeAuto = 'auto';
const themeNone = 'none';
const themeCustom = 'custom';

/// The default theme (the app gradient).
const themeDefault = 'default';

/// All built-in themes. Adding a theme is adding an entry here — no UI code
/// changes are needed.
const builtInThemes = <EventTheme>[
  EventTheme(
    id: 'tet',
    name: 'Tết Nguyên Đán',
    description: 'Hoa mai, hoa đào, đèn lồng và pháo hoa.',
    previewSprite: 'red_paper_lantern',
    light: [0xFFB71C1C, 0xFFE53935, 0xFFFFB300],
    dark: [0xFF5A0F0F, 0xFF8E1B1B, 0xFFA56F00],
    particles: [
      ParticleSpec(
        sprite: 'cherry_blossom',
        kind: ParticleKind.fall,
        count: 10,
        minSize: 0.05,
        maxSize: 0.09,
        speed: 0.05,
        sway: 0.05,
        spin: 1.1,
      ),
      ParticleSpec(
        sprite: 'blossom',
        kind: ParticleKind.fall,
        count: 8,
        minSize: 0.045,
        maxSize: 0.08,
        speed: 0.045,
        sway: 0.04,
        spin: -0.9,
      ),
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 12,
        minSize: 0.04,
        maxSize: 0.07,
      ),
    ],
    objects: [
      ObjectSpec(
        sprite: 'red_paper_lantern',
        x: 0.86,
        y: 0.2,
        size: 0.2,
        bob: 0.014,
        period: 3.4,
        tilt: 0.12,
      ),
      ObjectSpec(
        sprite: 'red_paper_lantern',
        x: 0.68,
        y: 0.1,
        size: 0.13,
        bob: 0.012,
        period: 2.8,
        tilt: 0.14,
        phaseShift: 1.3,
        from: CountdownPhase.near,
      ),
      ObjectSpec(
        sprite: 'red_envelope',
        x: 0.9,
        y: 0.8,
        size: 0.14,
        from: CountdownPhase.soon,
      ),
      ObjectSpec(
        sprite: 'tamale',
        x: 0.74,
        y: 0.86,
        size: 0.13,
        from: CountdownPhase.soon,
        phaseShift: 0.8,
      ),
    ],
    scenes: {SceneKind.branch, SceneKind.fireworks},
  ),
  EventTheme(
    id: 'travel',
    name: 'Du lịch / Kỳ nghỉ',
    description: 'Bầu trời xanh, mây trôi nhiều lớp và máy bay.',
    previewSprite: 'airplane',
    light: [0xFF3D8EF0, 0xFF6FB8FF, 0xFFBFE6FF],
    dark: [0xFF0B2347, 0xFF18407A, 0xFF35709F],
    particles: [
      ParticleSpec(
        sprite: 'bird',
        kind: ParticleKind.float,
        count: 3,
        minSize: 0.06,
        maxSize: 0.09,
        speed: 0.03,
        sway: 0.12,
        from: CountdownPhase.near,
      ),
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 6,
        minSize: 0.035,
        maxSize: 0.06,
      ),
    ],
    objects: [
      ObjectSpec(
        sprite: 'sun',
        x: 0.9,
        y: 0.18,
        size: 0.2,
        bob: 0.008,
        period: 5,
        tilt: 0.04,
      ),
    ],
    scenes: {
      SceneKind.sunGlow,
      SceneKind.sea,
      SceneKind.clouds,
      SceneKind.plane,
    },
  ),
  EventTheme(
    id: 'valentine',
    name: 'Valentine',
    description: 'Hồng pastel, trái tim và cánh hoa hồng.',
    previewSprite: 'red_heart',
    light: [0xFFFF7FA6, 0xFFFF5C8A, 0xFFFFB3C9],
    dark: [0xFF5A1330, 0xFF86204F, 0xFFA8436B],
    particles: [
      ParticleSpec(
        sprite: 'cherry_blossom',
        kind: ParticleKind.fall,
        count: 9,
        minSize: 0.045,
        maxSize: 0.08,
        speed: 0.045,
        sway: 0.05,
        spin: 0.9,
      ),
      ParticleSpec(
        sprite: 'red_heart',
        kind: ParticleKind.rise,
        count: 6,
        minSize: 0.05,
        maxSize: 0.09,
        speed: 0.05,
        sway: 0.03,
      ),
      ParticleSpec(
        sprite: 'pink_heart',
        kind: ParticleKind.rise,
        count: 5,
        minSize: 0.04,
        maxSize: 0.07,
        speed: 0.04,
        sway: 0.04,
        from: CountdownPhase.near,
      ),
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 10,
        minSize: 0.04,
        maxSize: 0.07,
      ),
    ],
    objects: [
      ObjectSpec(sprite: 'rose', x: 0.88, y: 0.22, size: 0.2, tilt: 0.1),
      ObjectSpec(
        sprite: 'sparkling_heart',
        x: 0.84,
        y: 0.82,
        size: 0.14,
        from: CountdownPhase.soon,
        phaseShift: 1.1,
      ),
    ],
    scenes: {SceneKind.bokeh},
  ),
  EventTheme(
    id: 'national_day',
    name: 'Quốc khánh 2/9',
    description: 'Cờ đỏ sao vàng tung bay, pháo hoa.',
    previewSprite: 'star',
    light: [0xFFB71C1C, 0xFFE53935, 0xFFFF8A65],
    dark: [0xFF4A0D0D, 0xFF7E1A1A, 0xFF9B4A35],
    particles: [
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 10,
        minSize: 0.04,
        maxSize: 0.07,
      ),
      ParticleSpec(
        sprite: 'glowing_star',
        kind: ParticleKind.twinkle,
        count: 4,
        minSize: 0.05,
        maxSize: 0.08,
        from: CountdownPhase.near,
      ),
    ],
    objects: [],
    scenes: {
      SceneKind.sunGlow,
      SceneKind.clouds,
      SceneKind.flag,
      SceneKind.fireworks,
    },
  ),
  EventTheme(
    id: 'christmas',
    name: 'Giáng sinh',
    description: 'Tuyết rơi, cây thông nhấp nháy, chuông và quà.',
    previewSprite: 'christmas_tree',
    light: [0xFF0B3D2E, 0xFF14664F, 0xFF2F8F72],
    dark: [0xFF051F17, 0xFF0A3426, 0xFF135540],
    particles: [
      ParticleSpec(
        sprite: 'snowflake',
        kind: ParticleKind.fall,
        count: 22,
        minSize: 0.025,
        maxSize: 0.07,
        speed: 0.07,
        sway: 0.05,
        spin: 0.7,
      ),
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 8,
        minSize: 0.035,
        maxSize: 0.06,
      ),
    ],
    objects: [
      ObjectSpec(
        sprite: 'christmas_tree',
        x: 0.84,
        y: 0.66,
        size: 0.34,
        bob: 0.004,
        tilt: 0.0,
      ),
      ObjectSpec(
        sprite: 'bell',
        x: 0.9,
        y: 0.1,
        size: 0.12,
        tilt: 0.28,
        period: 2.4,
        from: CountdownPhase.near,
      ),
      ObjectSpec(
        sprite: 'wrapped_gift',
        x: 0.6,
        y: 0.88,
        size: 0.14,
        from: CountdownPhase.soon,
      ),
    ],
    scenes: {SceneKind.treeLights},
  ),
  EventTheme(
    id: 'birthday',
    name: 'Sinh nhật',
    description: 'Bóng bay, confetti và bánh sinh nhật.',
    previewSprite: 'birthday_cake',
    light: [0xFFF59BC9, 0xFFA78BFA, 0xFF6CC3F5],
    dark: [0xFF4B2A5C, 0xFF3A3F8F, 0xFF2A6A8C],
    particles: [
      ParticleSpec(
        sprite: 'balloon',
        kind: ParticleKind.rise,
        count: 6,
        minSize: 0.09,
        maxSize: 0.14,
        speed: 0.05,
        sway: 0.04,
      ),
      ParticleSpec(
        kind: ParticleKind.fall,
        count: 22,
        minSize: 0.012,
        maxSize: 0.026,
        speed: 0.08,
        sway: 0.03,
        spin: 3,
      ),
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 9,
        minSize: 0.04,
        maxSize: 0.07,
      ),
    ],
    objects: [
      ObjectSpec(
        sprite: 'birthday_cake',
        x: 0.82,
        y: 0.78,
        size: 0.26,
        glow: true,
        tilt: 0.03,
      ),
    ],
    scenes: {SceneKind.bokeh},
  ),
  EventTheme(
    id: 'graduation',
    name: 'Tốt nghiệp',
    description: 'Mũ tốt nghiệp bay, giấy chứng nhận và confetti.',
    previewSprite: 'graduation_cap',
    light: [0xFF4F7DF0, 0xFF7A68EE, 0xFFB19BFA],
    dark: [0xFF16245A, 0xFF2D2A74, 0xFF473B93],
    particles: [
      ParticleSpec(
        sprite: 'graduation_cap',
        kind: ParticleKind.rise,
        count: 3,
        minSize: 0.08,
        maxSize: 0.12,
        speed: 0.045,
        sway: 0.05,
        spin: 1.4,
      ),
      ParticleSpec(
        sprite: 'ribbon',
        kind: ParticleKind.fall,
        count: 5,
        minSize: 0.05,
        maxSize: 0.08,
        speed: 0.05,
        sway: 0.05,
        spin: 1.0,
        from: CountdownPhase.near,
      ),
      ParticleSpec(
        kind: ParticleKind.fall,
        count: 24,
        minSize: 0.012,
        maxSize: 0.026,
        speed: 0.08,
        sway: 0.03,
        spin: 3,
        from: CountdownPhase.imminent,
      ),
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 9,
        minSize: 0.04,
        maxSize: 0.07,
      ),
    ],
    objects: [
      ObjectSpec(sprite: 'scroll', x: 0.86, y: 0.8, size: 0.2, tilt: 0.1),
      ObjectSpec(
        sprite: 'graduation_cap',
        x: 0.86,
        y: 0.2,
        size: 0.2,
        tilt: 0.14,
        period: 4,
      ),
    ],
    scenes: {SceneKind.bokeh},
  ),
  EventTheme(
    id: 'wedding',
    name: 'Đám cưới',
    description: 'Hồng pastel, bokeh lung linh và cặp nhẫn cưới.',
    previewSprite: 'ring',
    light: [0xFFF4A9C0, 0xFFE98BAA, 0xFFF9CBD8],
    dark: [0xFF5C2A3E, 0xFF7E3A55, 0xFF9C5873],
    particles: [
      ParticleSpec(
        sprite: 'cherry_blossom',
        kind: ParticleKind.fall,
        count: 8,
        minSize: 0.045,
        maxSize: 0.08,
        speed: 0.04,
        sway: 0.05,
        spin: 0.8,
      ),
      ParticleSpec(
        sprite: 'white_flower',
        kind: ParticleKind.float,
        count: 4,
        minSize: 0.05,
        maxSize: 0.08,
        speed: 0.03,
        sway: 0.08,
        from: CountdownPhase.near,
      ),
      ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 10,
        minSize: 0.04,
        maxSize: 0.07,
      ),
    ],
    objects: [
      ObjectSpec(
        sprite: 'ring',
        x: 0.84,
        y: 0.22,
        size: 0.17,
        tilt: 0.18,
        period: 4.2,
      ),
      ObjectSpec(
        sprite: 'ring',
        x: 0.9,
        y: 0.27,
        size: 0.14,
        tilt: -0.2,
        period: 3.6,
        phaseShift: 1.7,
      ),
      ObjectSpec(
        sprite: 'bouquet',
        x: 0.86,
        y: 0.82,
        size: 0.2,
        from: CountdownPhase.soon,
      ),
    ],
    scenes: {SceneKind.bokeh},
  ),
];

EventTheme? builtInThemeById(String id) {
  for (final t in builtInThemes) {
    if (t.id == id) return t;
  }
  return null;
}

// -------------------------------------------------------- app gradient

/// The default theme: the app's own Aurora Blaugrana gradient, no event
/// illustration.
EventTheme appGradientTheme() => EventTheme(
  id: themeDefault,
  name: 'Aurora',
  description: 'Gradient màu chủ đề của ứng dụng.',
  previewSprite: 'sparkles',
  light: _appGradient,
  dark: [for (final c in _appGradient) _darken(c)],
  scenes: const {},
);

const _appGradient = [0xFF1657B8, 0xFF6A2A9A, 0xFFA50044];

/// Plain gradient of the event's own colours: the fallback for an automatic
/// choice with no matching theme, so the event's "Nền" colour still shows.
EventTheme plainGradientTheme(List<int> colors) => EventTheme(
  id: themeDefault,
  name: 'Gradient',
  description: 'Gradient màu của sự kiện.',
  previewSprite: 'sparkles',
  light: colors,
  dark: [for (final c in colors) _darken(c)],
  scenes: const {},
);

// ---------------------------------------------------------- custom theme

enum CustomWeather { none, snow, petals, hearts, confetti }

enum CustomLight { none, sparkle, bokeh, glow }

/// Sprites the user may pick as the moving object of a custom theme.
const customObjectSprites = <String>[
  'rocket',
  'party_popper',
  'red_heart',
  'star',
  'wrapped_gift',
  'balloon',
  'birthday_cake',
  'airplane',
  'graduation_cap',
  'christmas_tree',
  'sun',
  'bouquet',
];

class CustomThemeSpec {
  const CustomThemeSpec({
    this.object,
    this.weather = CustomWeather.none,
    this.light = CustomLight.sparkle,
  });

  final String? object;
  final CustomWeather weather;
  final CustomLight light;

  CustomThemeSpec copyWith({
    String? Function()? object,
    CustomWeather? weather,
    CustomLight? light,
  }) => CustomThemeSpec(
    object: object != null ? object() : this.object,
    weather: weather ?? this.weather,
    light: light ?? this.light,
  );

  String toJson() => jsonEncode({
    'object': object,
    'weather': weather.name,
    'light': light.name,
  });

  /// Tolerant: unknown or corrupt input yields defaults.
  factory CustomThemeSpec.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const CustomThemeSpec();
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return const CustomThemeSpec();
      final obj = m['object'];
      return CustomThemeSpec(
        object: obj is String && customObjectSprites.contains(obj) ? obj : null,
        weather: CustomWeather.values.firstWhere(
          (w) => w.name == m['weather'],
          orElse: () => CustomWeather.none,
        ),
        light: CustomLight.values.firstWhere(
          (l) => l.name == m['light'],
          orElse: () => CustomLight.sparkle,
        ),
      );
    } catch (_) {
      return const CustomThemeSpec();
    }
  }
}

/// Builds a theme from the user's custom choices on top of [colors].
EventTheme buildCustomTheme(CustomThemeSpec spec, List<int> colors) {
  final particles = <ParticleSpec>[
    switch (spec.weather) {
      CustomWeather.snow => const ParticleSpec(
        sprite: 'snowflake',
        kind: ParticleKind.fall,
        count: 18,
        minSize: 0.025,
        maxSize: 0.07,
        speed: 0.07,
        spin: 0.7,
      ),
      CustomWeather.petals => const ParticleSpec(
        sprite: 'cherry_blossom',
        kind: ParticleKind.fall,
        count: 12,
        minSize: 0.045,
        maxSize: 0.08,
        speed: 0.05,
        sway: 0.05,
        spin: 1.0,
      ),
      CustomWeather.hearts => const ParticleSpec(
        sprite: 'red_heart',
        kind: ParticleKind.rise,
        count: 8,
        minSize: 0.045,
        maxSize: 0.08,
        speed: 0.05,
      ),
      CustomWeather.confetti => const ParticleSpec(
        kind: ParticleKind.fall,
        count: 26,
        minSize: 0.012,
        maxSize: 0.026,
        speed: 0.08,
        spin: 3,
      ),
      CustomWeather.none => const ParticleSpec(
        kind: ParticleKind.twinkle,
        count: 0,
      ),
    },
    if (spec.light == CustomLight.sparkle)
      const ParticleSpec(
        sprite: 'sparkles',
        kind: ParticleKind.twinkle,
        count: 12,
        minSize: 0.04,
        maxSize: 0.07,
      ),
  ].where((p) => p.count > 0).toList();
  return EventTheme(
    id: themeCustom,
    name: 'Tùy chỉnh',
    description: 'Tự chọn màu, vật thể, thời tiết và ánh sáng.',
    previewSprite: spec.object ?? 'sparkles',
    light: colors,
    dark: [for (final c in colors) _darken(c)],
    particles: particles,
    objects: [
      if (spec.object != null)
        ObjectSpec(sprite: spec.object!, x: 0.84, y: 0.24, size: 0.22),
    ],
    scenes: {
      if (spec.light == CustomLight.bokeh) SceneKind.bokeh,
      if (spec.light == CustomLight.glow) SceneKind.sunGlow,
    },
  );
}

int _darken(int argb) {
  final r = ((argb >> 16) & 0xFF) * 0.45;
  final g = ((argb >> 8) & 0xFF) * 0.45;
  final b = (argb & 0xFF) * 0.45;
  return 0xFF000000 | (r.round() << 16) | (g.round() << 8) | b.round();
}

// ------------------------------------------------------------- manager

/// Picks a built-in theme from an event title, or null when nothing fits.
String? detectThemeId(String title) {
  final t = foldVietnamese(title).toLowerCase();
  bool has(String pattern) => RegExp(pattern).hasMatch(t);
  if (has(r'\b(quoc khanh|2/9|2-9|2\.9)\b')) return 'national_day';
  if (has(r'\b(tet|nguyen dan|tet nguyen dan)\b')) return 'tet';
  if (has(r'\b(giang sinh|noel|christmas|xmas)\b')) return 'christmas';
  if (has(r'\b(valentine|14/2)\b')) return 'valentine';
  if (has(r'\b(sinh nhat|birthday)\b')) return 'birthday';
  if (has(r'\b(tot nghiep|graduation|le bao ve)\b')) return 'graduation';
  if (has(r'\b(dam cuoi|le cuoi|dam hoi|wedding|ket hon)\b')) return 'wedding';
  if (has(
    r'\b(du lich|ky nghi|nghi mat|chuyen di|vacation|holiday|trip|bay)\b',
  )) {
    return 'travel';
  }
  return null;
}

/// The theme to draw for a countdown. Never null: anything unknown, switched
/// off or unmatched falls back to a plain gradient of [fallbackColors].
///
/// [themeId] is the event's own choice (null = automatic, [themeDefault] =
/// the app gradient). [defaultId] is the user's global default ([themeAuto] or an id).
EventTheme resolveTheme({
  required String? themeId,
  required String? themeJson,
  required String title,
  required List<int> fallbackColors,
  String defaultId = themeAuto,
}) {
  var id = themeId;
  if (id == null || id == themeAuto) {
    id = defaultId == themeAuto ? detectThemeId(title) : defaultId;
  }
  if (id == themeCustom) {
    return buildCustomTheme(
      CustomThemeSpec.fromJson(themeJson),
      fallbackColors,
    );
  }
  if (id == themeDefault) return appGradientTheme();
  return (id == null ? null : builtInThemeById(id)) ??
      plainGradientTheme(fallbackColors);
}
