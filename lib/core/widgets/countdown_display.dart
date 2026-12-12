import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/moment_tokens.dart';

/// Splits a remaining [Duration] into display parts. Pure and unit-testable.
class CountdownParts {
  const CountdownParts({
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.isPast,
  });

  final int days;
  final int hours;
  final int minutes;
  final int seconds;
  final bool isPast;

  factory CountdownParts.fromDuration(Duration remaining) {
    final past = remaining.isNegative;
    final d = remaining.abs();
    return CountdownParts(
      days: d.inDays,
      hours: d.inHours % 24,
      minutes: d.inMinutes % 60,
      seconds: d.inSeconds % 60,
      isPast: past,
    );
  }
}

/// "Large number" countdown mode: big day count with h/m/s below.
class CountdownDisplay extends StatelessWidget {
  const CountdownDisplay({
    super.key,
    required this.remaining,
    this.color = Colors.white,
    this.showSeconds = true,
    this.numberSize = 56,
  });

  final Duration remaining;
  final Color color;
  final bool showSeconds;
  final double numberSize;

  @override
  Widget build(BuildContext context) {
    final parts = CountdownParts.fromDuration(remaining);
    String two(int v) => v.toString().padLeft(2, '0');
    final time = showSeconds
        ? '${two(parts.hours)} giờ ${two(parts.minutes)} phút ${two(parts.seconds)} giây'
        : '${two(parts.hours)} giờ ${two(parts.minutes)} phút';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          parts.isPast ? 'Đã qua' : 'Còn',
          style: TextStyle(color: color.withValues(alpha: 0.85), fontSize: 16),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${parts.days}',
              style: TextStyle(
                color: color,
                fontFamily: AppTheme.displayFamily,
                fontSize: numberSize,
                fontWeight: FontWeight.w700,
                height: 1.1,
                shadows: [
                  Shadow(
                    color: MomentColors.electric.withValues(alpha: 0.7),
                    blurRadius: 18,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'ngày',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Text(
          time,
          style: TextStyle(color: color.withValues(alpha: 0.85), fontSize: 14),
        ),
      ],
    );
  }
}
