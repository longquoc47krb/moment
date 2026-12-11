import 'package:flutter/material.dart';

import '../../domain/entities/entities.dart';
import '../format.dart';
import 'countdown_display.dart';

/// Renders a remaining duration in one of the three display modes.
class CountdownView extends StatelessWidget {
  const CountdownView({
    super.key,
    required this.remaining,
    required this.mode,
    this.progress = 0,
    this.color = Colors.white,
    this.compact = false,
  });

  final Duration remaining;
  final CountdownDisplayMode mode;

  /// 0..1 elapsed fraction, used by the circular mode.
  final double progress;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    switch (mode) {
      case CountdownDisplayMode.largeNumber:
        return CountdownDisplay(
          remaining: remaining,
          color: color,
          numberSize: compact ? 40 : 64,
          showSeconds: !compact,
        );
      case CountdownDisplayMode.circular:
        return _Circular(
          remaining: remaining,
          progress: progress,
          color: color,
          size: compact ? 96 : 220,
        );
      case CountdownDisplayMode.flipClock:
        return _FlipClock(remaining: remaining, color: color, compact: compact);
    }
  }
}

class _Circular extends StatelessWidget {
  const _Circular({
    required this.remaining,
    required this.progress,
    required this.color,
    required this.size,
  });

  final Duration remaining;
  final double progress;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = CountdownParts.fromDuration(remaining);
    final big = size > 150;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: progress.clamp(0, 1),
            strokeWidth: big ? 10 : 6,
            strokeCap: StrokeCap.round,
            backgroundColor: color.withValues(alpha: 0.25),
            color: color,
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${parts.days}',
                  style: TextStyle(
                    color: color,
                    fontSize: big ? 56 : 30,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
                Text(
                  parts.isPast ? 'ngày trước' : 'ngày',
                  style: TextStyle(color: color, fontSize: big ? 18 : 12),
                ),
                if (big)
                  Text(
                    '${two(parts.hours)}:${two(parts.minutes)}:${two(parts.seconds)}',
                    style: TextStyle(
                      color: color.withValues(alpha: 0.85),
                      fontSize: 16,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlipClock extends StatelessWidget {
  const _FlipClock({
    required this.remaining,
    required this.color,
    required this.compact,
  });

  final Duration remaining;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = CountdownParts.fromDuration(remaining);
    final units = <(String, int)>[
      ('Ngày', p.days),
      ('Giờ', p.hours),
      ('Phút', p.minutes),
      if (!compact) ('Giây', p.seconds),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final u in units)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _FlipTile(
                  text: u.$2 >= 100 ? '${u.$2}' : two(u.$2),
                  color: color,
                  small: compact,
                ),
                const SizedBox(height: 4),
                Text(
                  u.$1,
                  style: TextStyle(
                    color: color.withValues(alpha: 0.85),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FlipTile extends StatelessWidget {
  const _FlipTile({
    required this.text,
    required this.color,
    required this.small,
  });
  final String text;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 12,
        vertical: small ? 6 : 10,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: Text(
              text,
              key: ValueKey(text),
              style: TextStyle(
                color: color,
                fontSize: small ? 22 : 34,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          // Hinge line of the flip card.
          Positioned.fill(
            child: Center(
              child: Container(
                height: 1,
                color: Colors.black.withValues(alpha: 0.35),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
