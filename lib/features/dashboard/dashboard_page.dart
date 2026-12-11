import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/clock.dart';
import '../../core/format.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/emoji.dart';
import '../../core/ticker.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/indicators.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';
import '../../domain/queries.dart';
import '../countdown/countdown_card.dart';
import '../reminders/reminder_list_page.dart';
import '../tasks/task_tile.dart';

/// Time-of-day greeting.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h < 11) return 'Chào buổi sáng!';
  if (h < 13) return 'Chào buổi trưa!';
  if (h < 18) return 'Chào buổi chiều!';
  return 'Chào buổi tối!';
}

/// e.g. "Thứ 6, 11 tháng 12".
String formatVietnameseDate(DateTime d) {
  final weekday = d.weekday == DateTime.sunday
      ? 'Chủ Nhật'
      : 'Thứ ${d.weekday + 1}';
  return '$weekday, ${d.day} tháng ${d.month}';
}

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = context.palette;
    final now =
        ref.watch(minuteTickProvider).value ?? ref.watch(clockProvider)();
    final lunar = LunarCalendar.solarToLunar(now);

    final countdowns = ref.watch(countdownsProvider);
    final tasks = ref.watch(tasksProvider);
    final reminders = ref.watch(remindersProvider);

    final error = [
      countdowns,
      tasks,
      reminders,
    ].where((a) => a.hasError).map((a) => a.error).firstOrNull;

    final todayTasks = (tasks.value ?? const <TaskWithSubtasks>[])
        .where((t) => !t.task.isArchived && taskOnDay(t.task, now))
        .toList();
    final done = todayTasks.where((t) => t.task.isCompleted).length;
    final upcoming = (reminders.value ?? const <Reminder>[])
        .where((r) => !r.isCompleted && !r.remindAt.isBefore(now))
        .take(3)
        .toList();
    final hero = (countdowns.value ?? const <Countdown>[])
        .where((c) => !c.isArchived && !c.hasEnded(now))
        .firstOrNull;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          MomentDims.screenPadding,
          MomentDims.md,
          MomentDims.screenPadding,
          120,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greetingFor(now),
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: MomentDims.xs),
                    Text(
                      '${formatVietnameseDate(now)}  ·  ÂL ${lunarShort(lunar)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Cài đặt',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => context.go(Routes.settings),
              ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: MomentDims.md),
            GlassCard(child: ErrorState(message: '$error')),
          ],
          const SizedBox(height: MomentDims.lg),
          if (hero != null)
            CountdownCard(
              countdown: hero,
              now: now,
              hero: true,
              onTap: () => context.push('/countdown/${hero.id}'),
            )
          else
            GlassCard(
              onTap: () => context.push('/countdown/new'),
              child: Row(
                children: [
                  const EmojiIcon(Emoji.hourglass, size: 44),
                  const SizedBox(width: MomentDims.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chưa có sự kiện đếm ngược',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: MomentDims.xs),
                        Text(
                          'Chạm để tạo sự kiện quan trọng đầu tiên',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: MomentDims.md),
          GlassCard(
            onTap: () => context.go(Routes.tasks),
            child: Row(
              children: [
                ProgressRing(
                  value: todayTasks.isEmpty ? 0 : done / todayTasks.length,
                  label: '$done/${todayTasks.length}',
                ),
                const SizedBox(width: MomentDims.md),
                Expanded(
                  child: Text(
                    todayTasks.isEmpty
                        ? 'Chưa có công việc hôm nay'
                        : 'công việc hôm nay đã hoàn thành',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: MomentDims.lg),
          _SectionHeader(
            title: 'Nhắc hẹn sắp tới',
            onSeeAll: () => context.push(Routes.reminders),
          ),
          if (upcoming.isEmpty)
            const NoRemindersCard()
          else
            for (final r in upcoming)
              Padding(
                padding: const EdgeInsets.only(bottom: MomentDims.sm),
                child: ReminderTile(reminder: r, now: now),
              ),
          const SizedBox(height: MomentDims.lg),
          _SectionHeader(
            title: 'Công việc hôm nay',
            onSeeAll: () => context.go(Routes.tasks),
          ),
          if (todayTasks.isEmpty)
            GlassCard(
              child: EmptyState(
                compact: true,
                icon: Icons.check_circle_outline_rounded,
                title: 'Chưa có công việc nào hôm nay',
                actionLabel: 'Thêm công việc',
                onAction: () => context.push('/tasks/new'),
              ),
            )
          else
            for (final t in todayTasks.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: MomentDims.sm),
                child: TaskTile(
                  item: t,
                  now: now,
                  onToggle: (v) => ref
                      .read(taskRepositoryProvider)
                      .setCompleted(t.task.id, v),
                  onTap: () => context.push('/tasks/${t.task.id}'),
                ),
              ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onSeeAll});
  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MomentDims.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton(onPressed: onSeeAll, child: const Text('Xem tất cả')),
        ],
      ),
    );
  }
}
