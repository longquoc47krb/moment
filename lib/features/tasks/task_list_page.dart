import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/ticker.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/queries.dart';
import '../../domain/lunar/lunar_calendar.dart';
import 'task_tile.dart';

String filterLabel(TaskFilter f) => switch (f) {
  TaskFilter.today => 'Hôm nay',
  TaskFilter.tomorrow => 'Ngày mai',
  TaskFilter.next7Days => '7 ngày tới',
  TaskFilter.all => 'Tất cả',
  TaskFilter.pending => 'Chưa xong',
  TaskFilter.completed => 'Đã xong',
  TaskFilter.overdue => 'Quá hạn',
  TaskFilter.archived => 'Lưu trữ',
};

String sortLabel(TaskSort s) => switch (s) {
  TaskSort.manual => 'Thứ tự của tôi',
  TaskSort.deadline => 'Hạn chót',
  TaskSort.priority => 'Mức ưu tiên',
  TaskSort.created => 'Mới tạo',
};

class TaskListPage extends ConsumerStatefulWidget {
  const TaskListPage({super.key});

  @override
  ConsumerState<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends ConsumerState<TaskListPage> {
  final _search = TextEditingController();
  final _quick = TextEditingController();
  bool _searching = false;
  TaskFilter _filter = TaskFilter.today;
  TaskSort _sort = TaskSort.manual;
  int? _categoryId;
  DateTime? _day; // selected day in the strip (null = today)

  @override
  void dispose() {
    _search.dispose();
    _quick.dispose();
    super.dispose();
  }

  Future<void> _quickAdd(DateTime now) async {
    final title = _quick.text.trim();
    if (title.isEmpty) return;
    final due = _filter == TaskFilter.today
        ? (_day ?? dateOnly(now))
        : _filter == TaskFilter.tomorrow
        ? dateOnly(now).add(const Duration(days: 1))
        : null;
    final task = Task(
      id: 0,
      title: title,
      description: '',
      notes: '',
      dueAt: due,
      hasDueTime: false,
      priority: TaskPriority.medium,
      isCompleted: false,
      sortOrder: 0,
      repeat: RepeatRule.none,
      isArchived: false,
      createdAt: now,
    );
    await ref.read(taskRepositoryProvider).save(task, const []);
    _quick.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tasks = ref.watch(tasksProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final now = ref.watch(minuteTickProvider).value ?? DateTime.now();
    final today = dateOnly(now);
    final selected = _day ?? today;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MomentDims.screenPadding,
              MomentDims.sm,
              MomentDims.sm,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _searching
                      ? TextField(
                          controller: _search,
                          autofocus: true,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Tìm công việc…',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        )
                      : Text(
                          'Công việc',
                          style: theme.textTheme.headlineMedium,
                        ),
                ),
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
                PopupMenuButton<Object>(
                  tooltip: 'Lọc và sắp xếp',
                  icon: const Icon(Icons.tune_rounded),
                  onSelected: (v) => setState(() {
                    if (v is TaskFilter) {
                      _filter = v;
                      if (v != TaskFilter.today) _day = null;
                    } else if (v is TaskSort) {
                      _sort = v;
                    } else if (v is _CategoryChoice) {
                      _categoryId = v.id;
                    }
                  }),
                  itemBuilder: (_) => [
                    const PopupMenuItem(enabled: false, child: Text('Lọc')),
                    for (final f in TaskFilter.values)
                      CheckedPopupMenuItem(
                        value: f,
                        checked: f == _filter,
                        child: Text(filterLabel(f)),
                      ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(enabled: false, child: Text('Sắp xếp')),
                    for (final s in TaskSort.values)
                      CheckedPopupMenuItem(
                        value: s,
                        checked: s == _sort,
                        child: Text(sortLabel(s)),
                      ),
                    if (categories.isNotEmpty) ...[
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        enabled: false,
                        child: Text('Danh mục'),
                      ),
                      CheckedPopupMenuItem(
                        value: const _CategoryChoice(null),
                        checked: _categoryId == null,
                        child: const Text('Tất cả'),
                      ),
                      for (final c in categories)
                        CheckedPopupMenuItem(
                          value: _CategoryChoice(c.id),
                          checked: _categoryId == c.id,
                          child: Text(c.name),
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          _DateStrip(
            today: today,
            selected: selected,
            onSelect: (d) => setState(() {
              _day = d;
              _filter = TaskFilter.today;
            }),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: MomentDims.screenPadding,
              ),
              children: [
                for (final f in const [
                  TaskFilter.today,
                  TaskFilter.next7Days,
                  TaskFilter.all,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: MomentDims.sm),
                    child: ChoiceChip(
                      label: Text(
                        f == TaskFilter.today && selected != today
                            ? formatDate(selected).substring(0, 5)
                            : filterLabel(f),
                      ),
                      selected: _filter == f,
                      side: BorderSide.none,
                      onSelected: (_) => setState(() {
                        _filter = f;
                        if (f != TaskFilter.today) _day = null;
                      }),
                    ),
                  ),
                if (![
                  TaskFilter.today,
                  TaskFilter.next7Days,
                  TaskFilter.all,
                ].contains(_filter))
                  Chip(
                    label: Text(filterLabel(_filter)),
                    side: BorderSide.none,
                    backgroundColor: MomentColors.primary.withValues(
                      alpha: 0.18,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: tasks.when(
              loading: () => const LoadingState(),
              error: (e, _) => ErrorState(
                message: '$e',
                onRetry: () => ref.invalidate(tasksProvider),
              ),
              data: (all) {
                final items = filterTasks(
                  all,
                  filter: _filter,
                  now: now,
                  query: _search.text,
                  sort: _sort,
                  day: _day,
                  categoryId: _categoryId,
                );
                final canReorder =
                    _filter == TaskFilter.all &&
                    _sort == TaskSort.manual &&
                    _search.text.isEmpty &&
                    _categoryId == null;
                return _TaskBody(
                  items: items,
                  now: now,
                  canReorder: canReorder,
                  filtering: _search.text.isNotEmpty || _categoryId != null,
                  filter: _filter,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MomentDims.screenPadding,
              MomentDims.sm,
              88,
              MomentDims.sm,
            ),
            child: TextField(
              controller: _quick,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _quickAdd(now),
              decoration: InputDecoration(
                hintText: 'Thêm công việc nhanh…',
                prefixIcon: const Icon(Icons.add_task_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Thêm',
                  icon: const Icon(Icons.send_rounded),
                  onPressed: () => _quickAdd(now),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChoice {
  const _CategoryChoice(this.id);
  final int? id;
  @override
  bool operator ==(Object other) => other is _CategoryChoice && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _DateStrip extends StatelessWidget {
  const _DateStrip({
    required this.today,
    required this.selected,
    required this.onSelect,
  });

  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 76,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: MomentDims.screenPadding,
          vertical: MomentDims.sm,
        ),
        itemCount: 21,
        itemBuilder: (_, i) {
          final d = DateTime(today.year, today.month, today.day + i - 2);
          final isSel = sameDay(d, selected);
          final isToday = sameDay(d, today);
          return Padding(
            padding: const EdgeInsets.only(right: MomentDims.sm),
            child: Semantics(
              button: true,
              selected: isSel,
              label: formatLongDate(d),
              child: GestureDetector(
                onTap: () => onSelect(d),
                child: Container(
                  width: 52,
                  decoration: BoxDecoration(
                    gradient: isSel ? MomentColors.primaryGradient : null,
                    color: isSel ? null : p.glass,
                    borderRadius: BorderRadius.circular(16),
                    border: isToday && !isSel
                        ? Border.all(color: MomentColors.primary)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        weekdayShort(d.weekday),
                        style: TextStyle(
                          fontSize: 12,
                          color: isSel ? Colors.white70 : p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: isSel ? Colors.white : p.textPrimary,
                        ),
                      ),
                      Text(
                        lunarShort(LunarCalendar.solarToLunar(d)),
                        style: TextStyle(
                          fontSize: 9,
                          color: isSel ? Colors.white70 : p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TaskBody extends ConsumerWidget {
  const _TaskBody({
    required this.items,
    required this.now,
    required this.canReorder,
    required this.filtering,
    required this.filter,
  });

  final List<TaskWithSubtasks> items;
  final DateTime now;
  final bool canReorder;
  final bool filtering;
  final TaskFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(taskRepositoryProvider);
    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: filtering
                ? Icons.search_off_rounded
                : Icons.check_circle_outline_rounded,
            title: filtering
                ? 'Không tìm thấy công việc'
                : switch (filter) {
                    TaskFilter.completed => 'Chưa có công việc hoàn thành',
                    TaskFilter.overdue => 'Không có công việc quá hạn',
                    TaskFilter.archived => 'Chưa có công việc lưu trữ',
                    _ => 'Không có công việc',
                  },
            message: filtering
                ? 'Thử từ khóa hoặc danh mục khác.'
                : 'Nhập vào ô bên dưới để thêm nhanh.',
          ),
        ),
      );
    }

    Widget tile(TaskWithSubtasks e, {Widget? trailing}) => Dismissible(
      key: ValueKey('task-${e.task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: MomentDims.lg),
        decoration: BoxDecoration(
          color: MomentColors.danger,
          borderRadius: BorderRadius.circular(MomentDims.inputRadius + 4),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        await repo.delete(e.task.id);
        if (!context.mounted) return;
        showSnack(
          context,
          'Đã xóa "${e.task.title}"',
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => repo.save(e.task.copyWith(id: 0), [
              for (final s in e.subtasks) s,
            ]),
          ),
        );
      },
      child: TaskTile(
        item: e,
        now: now,
        trailing: trailing,
        onToggle: (v) => repo.setCompleted(e.task.id, v),
        onTap: () => context.push('/tasks/${e.task.id}'),
      ),
    );

    const pad = EdgeInsets.fromLTRB(
      MomentDims.screenPadding,
      MomentDims.sm,
      MomentDims.screenPadding,
      MomentDims.sm,
    );

    if (canReorder) {
      return ReorderableListView.builder(
        padding: pad,
        itemCount: items.length,
        buildDefaultDragHandles: false,
        onReorderItem: (oldIndex, newIndex) {
          final ids = [for (final e in items) e.task.id];
          final id = ids.removeAt(oldIndex);
          ids.insert(newIndex, id);
          repo.reorder(ids);
        },
        itemBuilder: (_, i) => Padding(
          key: ValueKey('row-${items[i].task.id}'),
          padding: const EdgeInsets.only(bottom: MomentDims.sm),
          child: tile(
            items[i],
            trailing: ReorderableDragStartListener(
              index: i,
              child: const Padding(
                padding: EdgeInsets.all(MomentDims.sm),
                child: Icon(Icons.drag_indicator_rounded),
              ),
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: pad,
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: MomentDims.sm),
      itemBuilder: (_, i) => tile(items[i]),
    );
  }
}
