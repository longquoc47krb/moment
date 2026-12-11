import 'package:flutter/material.dart';

import '../../domain/entities/entities.dart';
import '../theme/moment_tokens.dart';

/// Circular progress with centered label. [value] is 0..1.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.label,
    this.size = 64,
    this.color = MomentColors.primary,
  });

  final double value;
  final String label;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Tiến độ $label',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: value.clamp(0, 1),
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              backgroundColor: color.withValues(alpha: 0.15),
              color: color,
            ),
            Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: p.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension TaskPriorityX on TaskPriority {
  String get label => switch (this) {
    TaskPriority.low => 'Thấp',
    TaskPriority.medium => 'TB',
    TaskPriority.high => 'Cao',
    TaskPriority.urgent => 'Khẩn',
  };

  Color get color => switch (this) {
    TaskPriority.low => const Color(0xFF6E9BF5),
    TaskPriority.medium => MomentColors.warning,
    TaskPriority.high => MomentColors.danger,
    TaskPriority.urgent => const Color(0xFFD94A5B),
  };
}

/// Pill badge showing a priority.
class PriorityIndicator extends StatelessWidget {
  const PriorityIndicator({super.key, required this.priority});
  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final c = priority.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        priority.label,
        style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Round animated checkbox used in task rows and widgets.
class TaskCheckbox extends StatelessWidget {
  const TaskCheckbox({
    super.key,
    required this.checked,
    required this.onChanged,
  });

  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      checked: checked,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!checked),
        child: Padding(
          // 48dp minimum touch target.
          padding: const EdgeInsets.all(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: checked ? MomentColors.primary : Colors.transparent,
              border: Border.all(
                color: checked ? MomentColors.primary : p.textSecondary,
                width: 1.5,
              ),
            ),
            child: checked
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : null,
          ),
        ),
      ),
    );
  }
}
