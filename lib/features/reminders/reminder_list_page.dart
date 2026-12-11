import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/emoji.dart';
import '../../core/ticker.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/queries.dart';

String reminderRepeatLabel(RepeatRule r) => switch (r) {
  RepeatRule.none => 'Một lần',
  RepeatRule.daily => 'Hàng ngày',
  RepeatRule.weekly => 'Hàng tuần',
  RepeatRule.monthly => 'Hàng tháng',
  RepeatRule.yearly => 'Hàng năm',
  RepeatRule.lunarMonthly => 'Âm lịch hàng tháng',
  RepeatRule.lunarYearly => 'Âm lịch hàng năm',
};

class ReminderListPage extends ConsumerStatefulWidget {
  const ReminderListPage({super.key});

  @override
  ConsumerState<ReminderListPage> createState() => _ReminderListPageState();
}

class _ReminderListPageState extends ConsumerState<ReminderListPage> {
  final _search = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reminders = ref.watch(remindersProvider);
    final now = ref.watch(minuteTickProvider).value ?? DateTime.now();

    return MomentBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Quay lại',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: _searching
              ? TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(hintText: 'Tìm nhắc hẹn…'),
                )
              : const Text('Nhắc hẹn'),
          actions: [
            IconButton(
              tooltip: _searching ? 'Đóng tìm kiếm' : 'Tìm kiếm',
              icon: Icon(
                _searching ? Icons.close_rounded : Icons.search_rounded,
              ),
              onPressed: () => setState(() {
                _searching = !_searching;
                if (!_searching) _search.clear();
              }),
            ),
            IconButton(
              tooltip: 'Thêm nhắc hẹn',
              icon: const Icon(Icons.add_rounded),
              onPressed: () => context.push('/reminders/new'),
            ),
          ],
        ),
        body: reminders.when(
          loading: () => const LoadingState(),
          error: (e, _) => ErrorState(
            message: '$e',
            onRetry: () => ref.invalidate(remindersProvider),
          ),
          data: (all) {
            final g = groupReminders(all, now, query: _search.text);
            if (g.isEmpty) {
              final filtering = _search.text.isNotEmpty;
              return Center(
                child: EmptyState(
                  icon: filtering ? Icons.search_off_rounded : Emoji.bell,
                  title: filtering
                      ? 'Không tìm thấy nhắc hẹn'
                      : 'Chưa có nhắc hẹn',
                  message: filtering
                      ? null
                      : 'Tạo lời nhắc cho cuộc hẹn quan trọng.',
                  actionLabel: filtering ? null : 'Tạo nhắc hẹn',
                  onAction: () => context.push('/reminders/new'),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                MomentDims.screenPadding,
                MomentDims.sm,
                MomentDims.screenPadding,
                MomentDims.xl,
              ),
              children: [
                _Group(
                  title: 'Quá hạn',
                  items: g.overdue,
                  now: now,
                  danger: true,
                ),
                _Group(title: 'Hôm nay', items: g.today, now: now),
                _Group(title: 'Ngày mai', items: g.tomorrow, now: now),
                _Group(title: '7 ngày tới', items: g.next7Days, now: now),
                _Group(title: 'Sau đó', items: g.later, now: now),
                _Group(title: 'Đã hoàn thành', items: g.completed, now: now),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Group extends ConsumerWidget {
  const _Group({
    required this.title,
    required this.items,
    required this.now,
    this.danger = false,
  });

  final String title;
  final List<Reminder> items;
  final DateTime now;
  final bool danger;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: MomentDims.md,
            bottom: MomentDims.sm,
          ),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: danger ? MomentColors.danger : null),
          ),
        ),
        for (final r in items)
          Padding(
            padding: const EdgeInsets.only(bottom: MomentDims.sm),
            child: ReminderTile(reminder: r, now: now),
          ),
      ],
    );
  }
}

class ReminderTile extends ConsumerWidget {
  const ReminderTile({super.key, required this.reminder, required this.now});
  final Reminder reminder;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = reminder;
    final repo = ref.read(reminderRepositoryProvider);
    final p = context.palette;
    final theme = Theme.of(context);
    final sameToday = sameDay(r.remindAt, now);

    return Dismissible(
      key: ValueKey('rem-${r.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: MomentDims.lg),
        decoration: BoxDecoration(
          color: MomentColors.danger,
          borderRadius: BorderRadius.circular(MomentDims.cardRadius - 4),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        await repo.delete(r.id);
        if (!context.mounted) return;
        showSnack(
          context,
          'Đã xóa "${r.title}"',
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => repo.save(r.copyWith(id: 0)),
          ),
        );
      },
      child: GlassCard(
        radius: MomentDims.cardRadius - 4,
        padding: EdgeInsets.zero,
        onTap: () => context.push('/reminders/${r.id}/edit'),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MomentDims.md,
            vertical: MomentDims.sm + 4,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: MomentColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: EmojiIcon(
                  r.repeat == RepeatRule.none ? Emoji.bell : Emoji.repeatButton,
                  size: 26,
                ),
              ),
              const SizedBox(width: MomentDims.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: r.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: r.isCompleted ? p.textSecondary : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        sameToday
                            ? formatTime(r.remindAt)
                            : formatDateTime(r.remindAt),
                        if (r.location != null && r.location!.isNotEmpty)
                          r.location!,
                        if (r.repeat != RepeatRule.none)
                          reminderRepeatLabel(r.repeat),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: r.isCompleted
                    ? 'Bỏ hoàn thành'
                    : 'Đánh dấu hoàn thành',
                icon: Icon(
                  r.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: r.isCompleted ? MomentColors.primary : p.textSecondary,
                ),
                onPressed: () => repo.setCompleted(r.id, !r.isCompleted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Used by the dashboard when there is nothing upcoming.
class NoRemindersCard extends StatelessWidget {
  const NoRemindersCard({super.key});

  @override
  Widget build(BuildContext context) => GlassCard(
    child: EmptyState(
      compact: true,
      icon: Emoji.bell,
      title: 'Không có nhắc hẹn sắp tới',
      actionLabel: 'Tạo nhắc hẹn',
      onAction: () => context.push('/reminders/new'),
    ),
  );
}
