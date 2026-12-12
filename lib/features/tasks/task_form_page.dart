import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/theme/presets.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/indicators.dart';
import '../../core/widgets/lunar_picker.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';
import 'task_detail_page.dart' show repeatLabel;

class TaskFormPage extends ConsumerWidget {
  const TaskFormPage({super.key, this.id, this.initialDate});
  final int? id;
  final DateTime? initialDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) return _Form(initial: null, initialDate: initialDate);
    final async = ref.watch(taskByIdProvider(id!));
    return async.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (e, _) => Scaffold(body: ErrorState(message: '$e')),
      data: (item) => item == null
          ? Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Không tìm thấy công việc',
                ),
              ),
            )
          : _Form(initial: item),
    );
  }
}

class _SubtaskDraft {
  _SubtaskDraft(this.title, this.done);
  String title;
  bool done;
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.initial, this.initialDate});
  final TaskWithSubtasks? initial;
  final DateTime? initialDate;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _notes;
  final _newSub = TextEditingController();
  DateTime? _start;
  DateTime? _due;
  late bool _hasTime;
  late TaskPriority _priority;
  int? _categoryId;
  late RepeatRule _repeat;
  int? _remind;
  final List<_SubtaskDraft> _subs = [];
  bool _saving = false;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final t = widget.initial?.task;
    _title = TextEditingController(text: t?.title ?? '');
    _desc = TextEditingController(text: t?.description ?? '');
    _notes = TextEditingController(text: t?.notes ?? '');
    _start = t?.startDate;
    _due = t?.dueAt ?? widget.initialDate;
    _hasTime = t?.hasDueTime ?? false;
    _priority = t?.priority ?? TaskPriority.medium;
    _categoryId = t?.categoryId;
    _repeat = t?.repeat ?? RepeatRule.none;
    _remind = t?.remindBeforeMinutes;
    for (final s in widget.initial?.subtasks ?? const <Subtask>[]) {
      _subs.add(_SubtaskDraft(s.title, s.isDone));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _notes.dispose();
    _newSub.dispose();
    super.dispose();
  }

  void _addSub() {
    final text = _newSub.text.trim();
    if (text.isEmpty) return;
    setState(() => _subs.add(_SubtaskDraft(text, false)));
    _newSub.clear();
  }

  Future<void> _pickDue() async {
    final base = _due ?? DateTime.now();
    final d = await pickDate(context, initial: base);
    if (d != null) {
      setState(
        () => _due = DateTime(
          d.year,
          d.month,
          d.day,
          _hasTime ? base.hour : 0,
          _hasTime ? base.minute : 0,
        ),
      );
    }
  }

  Future<void> _pickDueLunar() async {
    final r = await showLunarDatePicker(
      context,
      initialSolar: _due ?? DateTime.now(),
    );
    if (r != null) {
      setState(
        () => _due = DateTime(
          r.solar.year,
          r.solar.month,
          r.solar.day,
          _hasTime ? _due!.hour : 0,
          _hasTime ? _due!.minute : 0,
        ),
      );
    }
  }

  Future<void> _pickDueTime() async {
    final base = _due ?? DateTime.now();
    final t = await pickTime(
      context,
      TimeOfDay(hour: base.hour, minute: base.minute),
    );
    if (t != null) {
      setState(() {
        _due = combine(base, t);
        _hasTime = true;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_start != null && _due != null && _due!.isBefore(_start!)) {
      showSnack(context, 'Deadline phải sau ngày bắt đầu');
      return;
    }
    if (_remind != null && _due == null) {
      showSnack(context, 'Cần chọn deadline để đặt nhắc nhở');
      return;
    }
    if (_repeat != RepeatRule.none && _due == null && _start == null) {
      showSnack(context, 'Cần chọn ngày để lặp lại công việc');
      return;
    }
    setState(() => _saving = true);
    final old = widget.initial?.task;
    final task = Task(
      id: old?.id ?? 0,
      title: _title.text.trim(),
      description: _desc.text.trim(),
      notes: _notes.text.trim(),
      startDate: _start,
      dueAt: _due,
      hasDueTime: _due != null && _hasTime,
      priority: _priority,
      categoryId: _categoryId,
      isCompleted: old?.isCompleted ?? false,
      completedAt: old?.completedAt,
      sortOrder: old?.sortOrder ?? 0,
      repeat: _repeat,
      remindBeforeMinutes: _remind,
      isArchived: old?.isArchived ?? false,
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    try {
      await ref.read(taskRepositoryProvider).save(task, [
        for (var i = 0; i < _subs.length; i++)
          Subtask(
            id: 0,
            taskId: old?.id ?? 0,
            title: _subs[i].title,
            isDone: _subs[i].done,
            sortOrder: i,
          ),
      ]);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Không thể lưu: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const [];

    return Form(
      key: _formKey,
      child: FormScaffold(
        title: _editing ? 'Chỉnh sửa công việc' : 'Thêm công việc',
        onSave: _saving ? null : _save,
        saveLabel: _editing ? 'Lưu' : 'Thêm',
        children: [
          const FieldLabel('Tên công việc *'),
          MomentTextField(
            controller: _title,
            hint: 'Ví dụ: Chuẩn bị thuyết trình',
            validator: requiredValidator,
            autofocus: !_editing,
          ),
          const FieldLabel('Mô tả'),
          MomentTextField(
            controller: _desc,
            hint: 'Mô tả (tùy chọn)',
            maxLines: 3,
          ),
          const FieldLabel('Ngày bắt đầu'),
          PickerTile(
            icon: Icons.play_arrow_rounded,
            value: _start == null ? null : formatLongDate(_start!),
            placeholder: 'Không có',
            onClear: () => setState(() => _start = null),
            onTap: () async {
              final d = await pickDate(
                context,
                initial: _start ?? DateTime.now(),
              );
              if (d != null) setState(() => _start = d);
            },
          ),
          const FieldLabel('Deadline'),
          PickerTile(
            icon: Icons.flag_outlined,
            value: _due == null
                ? null
                : '${formatLongDate(_due!)}  ·  ÂL ${lunarShort(LunarCalendar.solarToLunar(_due!))}',
            placeholder: 'Không có hạn',
            onClear: () => setState(() {
              _due = null;
              _hasTime = false;
            }),
            onTap: _pickDue,
            trailing: TextButton(
              onPressed: _pickDueLunar,
              child: const Text('Âm lịch'),
            ),
          ),
          const SizedBox(height: MomentDims.sm),
          PickerTile(
            icon: Icons.schedule_rounded,
            value: _due != null && _hasTime ? formatTime(_due!) : null,
            placeholder: 'Thêm giờ (ví dụ 14:30)',
            onClear: () => setState(() {
              _hasTime = false;
              if (_due != null) {
                _due = DateTime(_due!.year, _due!.month, _due!.day);
              }
            }),
            onTap: () async {
              // No deadline yet: a time implies today (undone if cancelled).
              final hadDue = _due != null;
              setState(() => _due ??= DateTime.now());
              await _pickDueTime();
              if (mounted && !hadDue && !_hasTime) setState(() => _due = null);
            },
          ),
          const FieldLabel('Mức độ ưu tiên'),
          ChoiceChips<TaskPriority>(
            options: TaskPriority.values,
            selected: _priority,
            onSelected: (v) => setState(() => _priority = v),
            labelOf: (v) => v.label,
            colorOf: (v) => v.color,
          ),
          const FieldLabel('Danh mục'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              ChoiceChip(
                label: const Text('Không'),
                selected: _categoryId == null,
                side: BorderSide.none,
                onSelected: (_) => setState(() => _categoryId = null),
              ),
              for (final c in categories)
                ChoiceChip(
                  label: Text(c.name),
                  selected: _categoryId == c.id,
                  selectedColor: Color(c.colorValue).withValues(alpha: 0.2),
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _categoryId = c.id),
                ),
            ],
          ),
          const FieldLabel('Công việc con'),
          for (var i = 0; i < _subs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: MomentDims.xs),
              child: Row(
                children: [
                  Checkbox(
                    value: _subs[i].done,
                    shape: const CircleBorder(),
                    onChanged: (v) =>
                        setState(() => _subs[i].done = v ?? false),
                  ),
                  Expanded(child: Text(_subs[i].title)),
                  IconButton(
                    tooltip: 'Xóa công việc con',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => setState(() => _subs.removeAt(i)),
                  ),
                ],
              ),
            ),
          TextField(
            controller: _newSub,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _addSub(),
            decoration: InputDecoration(
              hintText: 'Thêm công việc con…',
              suffixIcon: IconButton(
                tooltip: 'Thêm',
                icon: const Icon(Icons.add_rounded),
                onPressed: _addSub,
              ),
            ),
          ),
          const FieldLabel('Lặp lại'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              for (final r in const [
                RepeatRule.none,
                RepeatRule.daily,
                RepeatRule.weekly,
                RepeatRule.monthly,
                RepeatRule.yearly,
              ])
                ChoiceChip(
                  label: Text(repeatLabel(r)),
                  selected: _repeat == r,
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _repeat = r),
                ),
            ],
          ),
          const FieldLabel('Nhắc trước deadline'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              ChoiceChip(
                label: const Text('Không'),
                selected: _remind == null,
                side: BorderSide.none,
                onSelected: (_) => setState(() => _remind = null),
              ),
              for (final m in advancePresets)
                ChoiceChip(
                  label: Text(formatMinutes(m)),
                  selected: _remind == m,
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _remind = m),
                ),
            ],
          ),
          const FieldLabel('Ghi chú'),
          MomentTextField(
            controller: _notes,
            hint: 'Ghi chú (tùy chọn)',
            maxLines: 4,
          ),
        ],
      ),
    );
  }
}
