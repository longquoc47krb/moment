import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/indicators.dart';
import '../../domain/entities/entities.dart';
import '../../domain/queries.dart';

String describeDue(Task t, DateTime now) {
  final due = t.dueAt;
  if (due == null) return 'Không có hạn';
  final today = dateOnly(now);
  final d = dateOnly(due);
  final diff = d.difference(today).inDays;
  final dayLabel = switch (diff) {
    0 => 'Hôm nay',
    1 => 'Ngày mai',
    -1 => 'Hôm qua',
    _ => formatDate(due),
  };
  return t.hasDueTime ? 'Trước ${formatTime(due)} · $dayLabel' : dayLabel;
}

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.item,
    required this.now,
    required this.onToggle,
    required this.onTap,
    this.trailing,
  });

  final TaskWithSubtasks item;
  final DateTime now;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = item.task;
    final p = context.palette;
    final overdue = t.isOverdue(now);
    final theme = Theme.of(context);
    final barColor = t.priority.color;

    return Material(
      color: p.glass,
      borderRadius: BorderRadius.circular(MomentDims.inputRadius + 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(MomentDims.inputRadius + 4),
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                margin: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: t.isCompleted
                      ? p.textSecondary.withValues(alpha: 0.3)
                      : barColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              TaskCheckbox(checked: t.isCompleted, onChanged: onToggle),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: MomentDims.sm + 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          decoration: t.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: t.isCompleted ? p.textSecondary : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              describeDue(t, now),
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: overdue ? MomentColors.danger : null,
                                fontWeight: overdue
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (item.subtasks.isNotEmpty) ...[
                            const SizedBox(width: MomentDims.sm),
                            Icon(
                              Icons.checklist_rounded,
                              size: 14,
                              color: p.textSecondary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${item.doneCount}/${item.subtasks.length}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (t.repeat != RepeatRule.none) ...[
                            const SizedBox(width: MomentDims.sm),
                            Icon(
                              Icons.repeat_rounded,
                              size: 14,
                              color: p.textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: MomentDims.sm),
                child: Center(child: PriorityIndicator(priority: t.priority)),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
