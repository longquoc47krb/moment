import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/emoji.dart';
import '../../core/ticker.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/countdown_views.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';
import '../../core/event_theme/event_background.dart';
import 'countdown_card.dart';

class CountdownDetailPage extends ConsumerWidget {
  const CountdownDetailPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(countdownByIdProvider(id));
    return async.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (e, _) => Scaffold(body: ErrorState(message: '$e')),
      data: (c) {
        if (c == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Không tìm thấy sự kiện',
                message: 'Sự kiện có thể đã bị xóa.',
              ),
            ),
          );
        }
        return _Body(countdown: c);
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.countdown});
  final Countdown countdown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = countdown;
    final repo = ref.read(countdownRepositoryProvider);
    final now = ref.watch(secondTickProvider).value ?? DateTime.now();
    final remaining = c.targetAt.difference(now);
    final total = c.targetAt.difference(c.createdAt).inSeconds;
    final progress = total <= 0
        ? 1.0
        : (now.difference(c.createdAt).inSeconds / total);
    final theme = Theme.of(context);
    final p = context.palette;
    final lunar = LunarCalendar.solarToLunar(c.targetAt);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final category = categories.where((e) => e.id == c.categoryId).firstOrNull;

    Future<void> delete() async {
      final ok = await confirm(
        context,
        title: 'Xóa sự kiện?',
        message: 'Sự kiện "${c.title}" sẽ bị xóa vĩnh viễn.',
      );
      if (!ok || !context.mounted) return;
      await repo.delete(c.id);
      if (context.mounted) context.pop();
    }

    return MomentBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Quay lại',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          actions: [
            IconButton(
              tooltip: c.isPinned ? 'Bỏ ghim' : 'Ghim',
              icon: Icon(
                c.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              ),
              onPressed: () => repo.setPinned(c.id, !c.isPinned),
            ),
            IconButton(
              tooltip: 'Chỉnh sửa',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/countdown/${c.id}/edit'),
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                switch (v) {
                  case 'duplicate':
                    final newId = await repo.duplicate(c.id);
                    if (context.mounted) {
                      showSnack(context, 'Đã nhân bản sự kiện');
                      context.pushReplacement('/countdown/$newId');
                    }
                  case 'archive':
                    await repo.setArchived(c.id, !c.isArchived);
                    if (context.mounted) {
                      showSnack(
                        context,
                        c.isArchived ? 'Đã bỏ lưu trữ' : 'Đã lưu trữ sự kiện',
                      );
                    }
                  case 'delete':
                    await delete();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'duplicate',
                  child: Text('Nhân bản'),
                ),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(c.isArchived ? 'Bỏ lưu trữ' : 'Lưu trữ'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            CountdownBackground(
              countdown: c,
              radius: 32,
              now: now,
              glass: true,
              scrim: BackgroundScrim.center,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    MomentDims.screenPadding,
                    72,
                    MomentDims.screenPadding,
                    MomentDims.xl,
                  ),
                  child: Column(
                    children: [
                      EmojiIcon(emojiAt(c.iconIndex), size: 56),
                      const SizedBox(height: MomentDims.sm),
                      Text(
                        c.title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: MomentDims.lg),
                      Center(
                        child: CountdownView(
                          remaining: remaining,
                          mode: c.displayMode,
                          progress: progress,
                        ),
                      ),
                      const SizedBox(height: MomentDims.lg),
                      Text(
                        formatDateTime(c.targetAt),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                      if (c.endAt != null)
                        Text(
                          'đến ${formatDateTime(c.endAt!)}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        'Âm lịch: ${lunarLong(lunar)}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(MomentDims.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.description.isNotEmpty) ...[
                    GlassCard(
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          c.description,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ),
                    const SizedBox(height: MomentDims.md),
                  ],
                  GlassCard(
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.notifications_none_rounded,
                          label: 'Nhắc trước',
                          value: c.remindBeforeMinutes == null
                              ? 'Không'
                              : formatMinutes(c.remindBeforeMinutes!),
                        ),
                        _InfoRow(
                          icon: Icons.label_outline_rounded,
                          label: 'Danh mục',
                          value: category?.name ?? 'Không có',
                        ),
                        _InfoRow(
                          icon: Icons.dashboard_customize_outlined,
                          label: 'Kiểu hiển thị',
                          value: switch (c.displayMode) {
                            CountdownDisplayMode.largeNumber => 'Số lớn',
                            CountdownDisplayMode.circular => 'Vòng tròn',
                            CountdownDisplayMode.flipClock => 'Đồng hồ lật',
                          },
                        ),
                        if (c.hasEnded(now))
                          _InfoRow(
                            icon: Icons.check_circle_outline_rounded,
                            label: 'Trạng thái',
                            value: 'Đã kết thúc',
                            valueColor: p.textSecondary,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: MomentDims.lg),
                  PrimaryButton(
                    label: 'Chỉnh sửa',
                    icon: Icons.edit_outlined,
                    onPressed: () => context.push('/countdown/${c.id}/edit'),
                  ),
                  const SizedBox(height: MomentDims.sm),
                  SecondaryButton(
                    label: 'Xóa sự kiện',
                    icon: Icons.delete_outline_rounded,
                    destructive: true,
                    onPressed: delete,
                  ),
                  const SizedBox(height: MomentDims.lg),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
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
              style: TextStyle(color: valueColor ?? p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
