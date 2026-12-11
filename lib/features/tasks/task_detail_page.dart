import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/ticker.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/indicators.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';

String repeatLabel(RepeatRule r) => switch (r) {
  RepeatRule.none => 'Không lặp lại',
  RepeatRule.daily => 'Hàng ngày',
  RepeatRule.weekly => 'Hàng tuần',
  RepeatRule.monthly => 'Hàng tháng',
  RepeatRule.yearly => 'Hàng năm',
  RepeatRule.lunarMonthly => 'Âm lịch hàng tháng',
  RepeatRule.lunarYearly => 'Âm lịch hàng năm',
};

class TaskDetailPage extends ConsumerWidget {
  const TaskDetailPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(taskByIdProvider(id));
    return async.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (e, _) => Scaffold(body: ErrorState(message: '$e')),
      data: (item) {
        if (item == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Không tìm thấy công việc',
                message: 'Công việc có thể đã bị xóa.',
              ),
            ),
          );
        }
        return _Body(item: item);
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.item});
  final TaskWithSubtasks item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = item.task;
    final repo = ref.read(taskRepositoryProvider);
    final theme = Theme.of(context);
    final p = context.palette;
    final now = ref.watch(minuteTickProvider).value ?? DateTime.now();
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final category = categories.where((c) => c.id == t.categoryId).firstOrNull;

    Future<void> delete() async {
      final ok = await confirm(
        context,
        title: 'Xóa công việc?',
        message: '"${t.title}" sẽ bị xóa vĩnh viễn.',
      );
      if (!ok || !context.mounted) return;
      await repo.delete(t.id);
      if (context.mounted) context.pop();
    }

    Widget row(IconData icon, String label, String value, {Color? color}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: MomentDims.sm),
          child: Row(
            children: [
              Icon(icon, size: 20, color: MomentColors.primary),
              const SizedBox(width: MomentDims.sm + 4),
              Expanded(child: Text(label)),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: TextStyle(color: color ?? p.textSecondary),
                ),
              ),
            ],
          ),
        );

    return MomentBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Quay lại',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: const Text('Chi tiết công việc'),
          actions: [
            IconButton(
              tooltip: 'Chỉnh sửa',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/tasks/${t.id}/edit'),
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'archive') {
                  await repo.setArchived(t.id, !t.isArchived);
                  if (context.mounted) {
                    showSnack(
                      context,
                      t.isArchived ? 'Đã bỏ lưu trữ' : 'Đã lưu trữ công việc',
                    );
                  }
                } else if (v == 'delete') {
                  await delete();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'archive',
                  child: Text(t.isArchived ? 'Bỏ lưu trữ' : 'Lưu trữ'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(MomentDims.screenPadding),
          children: [
            Row(
              children: [
                TaskCheckbox(
                  checked: t.isCompleted,
                  onChanged: (v) => repo.setCompleted(t.id, v),
                ),
                Expanded(
                  child: Text(
                    t.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      decoration: t.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                PriorityIndicator(priority: t.priority),
              ],
            ),
            if (t.description.isNotEmpty) ...[
              const SizedBox(height: MomentDims.sm),
              Padding(
                padding: const EdgeInsets.only(left: 48),
                child: Text(t.description, style: theme.textTheme.bodyLarge),
              ),
            ],
            const SizedBox(height: MomentDims.md),
            GlassCard(
              child: Column(
                children: [
                  row(
                    Icons.play_arrow_rounded,
                    'Ngày bắt đầu',
                    t.startDate == null ? 'Không' : formatDate(t.startDate!),
                  ),
                  row(
                    Icons.flag_outlined,
                    'Deadline',
                    t.dueAt == null
                        ? 'Không'
                        : '${describeDeadline(t.dueAt!, t.hasDueTime)}  ·  ÂL ${lunarShort(LunarCalendar.solarToLunar(t.dueAt!))}',
                    color: t.isOverdue(now) ? MomentColors.danger : null,
                  ),
                  row(
                    Icons.label_outline_rounded,
                    'Danh mục',
                    category?.name ?? 'Không có',
                  ),
                  row(Icons.repeat_rounded, 'Lặp lại', repeatLabel(t.repeat)),
                  row(
                    Icons.notifications_none_rounded,
                    'Nhắc deadline',
                    t.remindBeforeMinutes == null
                        ? 'Không'
                        : 'Trước ${formatMinutes(t.remindBeforeMinutes!)}',
                  ),
                ],
              ),
            ),
            if (item.subtasks.isNotEmpty) ...[
              const FieldLabel('Công việc con'),
              GlassCard(
                padding: const EdgeInsets.symmetric(vertical: MomentDims.xs),
                child: Column(
                  children: [
                    for (final s in item.subtasks)
                      Row(
                        children: [
                          TaskCheckbox(
                            checked: s.isDone,
                            onChanged: (v) => repo.setSubtaskDone(s.id, v),
                          ),
                          Expanded(
                            child: Text(
                              s.title,
                              style: TextStyle(
                                decoration: s.isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: s.isDone ? p.textSecondary : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
            if (t.notes.isNotEmpty) ...[
              const FieldLabel('Ghi chú'),
              GlassCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Text(t.notes, style: theme.textTheme.bodyLarge),
                ),
              ),
            ],
            const SizedBox(height: MomentDims.lg),
            PrimaryButton(
              label: t.isCompleted ? 'Đánh dấu chưa xong' : 'Hoàn thành',
              icon: t.isCompleted
                  ? Icons.undo_rounded
                  : Icons.check_circle_outline_rounded,
              onPressed: () => repo.setCompleted(t.id, !t.isCompleted),
            ),
            const SizedBox(height: MomentDims.sm),
            SecondaryButton(
              label: 'Xóa công việc',
              icon: Icons.delete_outline_rounded,
              destructive: true,
              onPressed: delete,
            ),
          ],
        ),
      ),
    );
  }
}
