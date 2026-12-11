import 'package:flutter/material.dart';

import '../../domain/event_theme/event_theme.dart';
import 'background_clock.dart';
import 'sprite_cache.dart';
import 'theme_painter.dart';

/// The animated background of a countdown: fills its parent, draws [theme]
/// for [phase], and fades when the theme changes.
///
/// Reusable on the card, the detail header and the preview. Put content in
/// [child]; a soft scrim keeps text readable on any theme.
class EventBackground extends StatefulWidget {
  const EventBackground({
    super.key,
    required this.theme,
    required this.phase,
    required this.profile,
    this.child,
    this.scrim = true,
    this.radius = BorderRadius.zero,
  });

  /// null → nothing is drawn but the [child].
  final EventTheme? theme;
  final CountdownPhase phase;
  final MotionProfile profile;
  final Widget? child;
  final bool scrim;
  final BorderRadius radius;

  @override
  State<EventBackground> createState() => _EventBackgroundState();
}

class _EventBackgroundState extends State<EventBackground> {
  bool _ready = false;
  int? _acquiredFps;
  bool _tickerEnabled = true;
  BackgroundClock get _clock => BackgroundClock.instance;

  @override
  void initState() {
    super.initState();
    _loadSprites();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncClock();
  }

  @override
  void didUpdateWidget(EventBackground old) {
    super.didUpdateWidget(old);
    if (old.theme?.id != widget.theme?.id || old.theme != widget.theme) {
      _loadSprites();
    }
    _syncClock();
  }

  Future<void> _loadSprites() async {
    final t = widget.theme;
    if (t == null) return;
    final cache = SpriteCache.instance;
    if (t.sprites.every(cache.has)) {
      _ready = true;
      return;
    }
    _ready = false;
    await cache.ensure(t.sprites);
    if (mounted) setState(() => _ready = true);
  }

  void _syncClock() {
    final want =
        widget.theme != null && widget.profile.animate && _tickerEnabled
        ? widget.profile.fps
        : null;
    if (want == _acquiredFps) return;
    if (_acquiredFps != null) _clock.release(_acquiredFps!);
    _acquiredFps = want;
    if (want != null) _clock.acquire(want);
  }

  @override
  void dispose() {
    if (_acquiredFps != null) _clock.release(_acquiredFps!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget layer;
    if (theme == null) {
      layer = const SizedBox.expand(key: ValueKey('none'));
    } else {
      final animated = widget.profile.animate && _tickerEnabled;
      final key = ValueKey(
        '${theme.id}|$dark|${theme.light.first}|${theme.sprites.toList()..sort()}'
        '|${theme.scenes.map((e) => e.name).toList()..sort()}',
      );
      layer = RepaintBoundary(
        key: key,
        child: CustomPaint(
          size: Size.infinite,
          painter: ThemePainter(
            theme: theme,
            phase: widget.phase,
            density: widget.profile.density,
            dark: dark,
            clock: animated ? _clock : null,
          ),
          isComplex: true,
          willChange: animated,
        ),
      );
      if (!_ready) layer = SizedBox.expand(key: key);
    }
    return ClipRRect(
      borderRadius: widget.radius,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: layer,
            ),
          ),
          if (theme != null && widget.scrim)
            const Positioned.fill(child: _Scrim()),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

/// Darkens the text side so titles and counts keep contrast on bright themes.
class _Scrim extends StatelessWidget {
  const _Scrim();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0x59000000), Color(0x00000000)],
          stops: [0.0, 0.8],
        ),
      ),
    ),
  );
}
