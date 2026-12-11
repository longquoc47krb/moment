import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/theme/presets.dart';
import '../../core/widgets/emoji.dart';
import '../../core/widgets/countdown_display.dart';
import '../../domain/entities/entities.dart';

/// Event background: user image (with a scrim for legibility) or gradient.
class CountdownBackground extends StatelessWidget {
  const CountdownBackground({
    super.key,
    required this.countdown,
    required this.child,
    this.radius = MomentDims.cardRadius,
  });

  final Countdown countdown;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final path = countdown.imagePath;
    final file = path == null ? null : File(path);
    final hasImage = file != null && file.existsSync();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: hasImage
                ? Image.file(file, fit: BoxFit.cover)
                : DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: gradientAt(countdown.gradientIndex),
                    ),
                  ),
          ),
          if (hasImage)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.05),
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Summary card used in the list, grid and dashboard.
class CountdownCard extends StatelessWidget {
  const CountdownCard({
    super.key,
    required this.countdown,
    required this.now,
    required this.onTap,
    this.hero = false,
  });

  final Countdown countdown;
  final DateTime now;
  final VoidCallback onTap;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final c = countdown;
    final remaining = c.targetAt.difference(now);
    final parts = CountdownParts.fromDuration(remaining);
    final ended = c.hasEnded(now);
    final big = hero ? 56.0 : 36.0;

    return Semantics(
      button: true,
      label:
          '${c.title}, ${ended ? 'đã qua' : 'còn'} ${parts.days} ngày, ${formatDate(c.targetAt)}',
      child: GestureDetector(
        onTap: onTap,
        child: CountdownBackground(
          countdown: c,
          child: Padding(
            padding: EdgeInsets.all(hero ? MomentDims.lg : MomentDims.md),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: hero ? 168 : 132),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      EmojiIcon(emojiAt(c.iconIndex), size: 30),
                      const Spacer(),
                      if (c.isPinned)
                        const Icon(
                          Icons.push_pin_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                    ],
                  ),
                  const SizedBox(height: MomentDims.sm),
                  Text(
                    ended ? 'Đã qua' : 'Còn',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${parts.days}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: big,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'ngày',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        color: Colors.white70,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          c.isLunar && c.lunarDay != null
                              ? '${formatDate(c.targetAt)} (${c.lunarDay}/${c.lunarMonth}${c.lunarLeap ? 'N' : ''} ÂL)'
                              : formatDate(c.targetAt),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
