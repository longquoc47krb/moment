import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/theme/presets.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';
import '../../domain/recurrence.dart';
import 'reminder_list_page.dart' show reminderRepeatLabel;

class ReminderFormPage extends ConsumerWidget {
  const ReminderFormPage({super.key, this.id, this.initialDate});
  final int? id;
  final DateTime? initialDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) return _Form(initial: null, initialDate: initialDate);
    final async = ref.watch(reminderByIdProvider(id!));
    return async.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (e, _) => Scaffold(body: ErrorState(message: '$e')),
      data: (r) => r == null
          ? Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Không tìm thấy nhắc hẹn',
                ),
              ),
            )
          : _Form(initial: r),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.initial, this.initialDate});
  final Reminder? initial;
  final DateTime? initialDate;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _location;
  late DateTime _date;
  late TimeOfDay _time;
  late RepeatRule _repeat;
  int _lunarDay = 1;
  int _lunarMonth = 1;
  late LeapMonthPolicy _leap;
  late MissingDayPolicy _missing;
  late Set<int> _advance;
  bool _saving = false;

  bool get _editing => widget.initial != null;
  bool get _isLunarRule =>
      _repeat == RepeatRule.lunarMonthly || _repeat == RepeatRule.lunarYearly;

  @override
  void initState() {
    super.initState();
    final r = widget.initial;
    _title = TextEditingController(text: r?.title ?? '');
    _desc = TextEditingController(text: r?.description ?? '');
    _location = TextEditingController(text: r?.location ?? '');
    final base =
        r?.remindAt ??
        widget.initialDate ??
        DateTime.now().add(const Duration(hours: 1));
    _date = DateTime(base.year, base.month, base.day);
    _time = r != null || widget.initialDate == null
        ? TimeOfDay(hour: base.hour, minute: base.minute)
        : const TimeOfDay(hour: 9, minute: 0);
    _repeat = r?.repeat ?? RepeatRule.none;
    _leap = r?.leapPolicy ?? LeapMonthPolicy.regularOnly;
    _missing = r?.missingDayPolicy ?? MissingDayPolicy.lastDayOfMonth;
    _advance = {...?r?.advanceMinutes};
    if (r?.lunarDay != null) {
      _lunarDay = r!.lunarDay!;
      _lunarMonth = r.lunarMonth ?? 1;
    } else {
      final l = LunarCalendar.solarToLunar(base);
      _lunarDay = l.day;
      _lunarMonth = l.month;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _location.dispose();
    super.dispose();
  }

  /// First occurrence for the current lunar rule, from today onwards.
  DateTime? get _lunarFirst {
    if (!_isLunarRule) return null;
    final now = DateTime.now();
    return nextOccurrence(
      from: DateTime(
        now.year,
        now.month,
        now.day - 1,
        _time.hour,
        _time.minute,
      ),
      rule: _repeat,
      lunarDay: _lunarDay,
      lunarMonth: _repeat == RepeatRule.lunarYearly ? _lunarMonth : null,
      leapPolicy: _leap,
      missingDayPolicy: _missing,
    );
  }

  Future<void> _addCustomAdvance() async {
    final ctrl = TextEditingController();
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nhắc trước (phút)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Ví dụ: 45'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              Navigator.pop(ctx, v != null && v > 0 ? v : null);
            },
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (minutes != null) setState(() => _advance.add(minutes));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    DateTime remindAt = combine(_date, _time);
    if (_isLunarRule) {
      final first = _lunarFirst;
      if (first == null) {
        showSnack(
          context,
          'Không tìm được ngày âm lịch phù hợp với lựa chọn này',
        );
        return;
      }
      remindAt = first;
    }
    setState(() => _saving = true);
    final old = widget.initial;
    final loc = _location.text.trim();
    final r = Reminder(
      id: old?.id ?? 0,
      title: _title.text.trim(),
      description: _desc.text.trim(),
      location: loc.isEmpty ? null : loc,
      remindAt: remindAt,
      repeat: _repeat,
      advanceMinutes: (_advance.toList()..sort()),
      isCompleted: old?.isCompleted ?? false,
      completedAt: old?.completedAt,
      lunarDay: _isLunarRule ? _lunarDay : null,
      lunarMonth: _repeat == RepeatRule.lunarYearly ? _lunarMonth : null,
      leapPolicy: _leap,
      missingDayPolicy: _missing,
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    try {
      await ref.read(reminderRepositoryProvider).save(r);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Không thể lưu: $e');
      }
    }
  }

  Future<void> _delete() async {
    final old = widget.initial!;
    final ok = await confirm(
      context,
      title: 'Xóa nhắc hẹn?',
      message: '"${old.title}" sẽ bị xóa vĩnh viễn.',
    );
    if (!ok || !mounted) return;
    await ref.read(reminderRepositoryProvider).delete(old.id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final lunarOfDate = LunarCalendar.solarToLunar(_date);
    final first = _lunarFirst;
    final customAdvance = _advance.where((m) => !advancePresets.contains(m));

    return Form(
      key: _formKey,
      child: FormScaffold(
        title: _editing ? 'Chỉnh sửa nhắc hẹn' : 'Tạo nhắc hẹn',
        onSave: _saving ? null : _save,
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Xóa',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
        children: [
          const FieldLabel('Tiêu đề *'),
          MomentTextField(
            controller: _title,
            hint: 'Ví dụ: Họp nhóm dự án',
            validator: requiredValidator,
            autofocus: !_editing,
          ),
          const FieldLabel('Lặp lại'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              for (final r in RepeatRule.values)
                ChoiceChip(
                  label: Text(reminderRepeatLabel(r)),
                  selected: _repeat == r,
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _repeat = r),
                ),
            ],
          ),
          if (_isLunarRule) ...[
            const FieldLabel('Ngày âm lịch'),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _lunarDay,
                    decoration: const InputDecoration(labelText: 'Ngày'),
                    items: [
                      for (var d = 1; d <= 30; d++)
                        DropdownMenuItem(value: d, child: Text('$d')),
                    ],
                    onChanged: (v) => setState(() => _lunarDay = v!),
                  ),
                ),
                if (_repeat == RepeatRule.lunarYearly) ...[
                  const SizedBox(width: MomentDims.sm),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _lunarMonth,
                      decoration: const InputDecoration(labelText: 'Tháng'),
                      items: [
                        for (var m = 1; m <= 12; m++)
                          DropdownMenuItem(value: m, child: Text('$m')),
                      ],
                      onChanged: (v) => setState(() => _lunarMonth = v!),
                    ),
                  ),
                ],
              ],
            ),
            if (_repeat == RepeatRule.lunarMonthly)
              Padding(
                padding: const EdgeInsets.only(top: MomentDims.sm),
                child: Wrap(
                  spacing: MomentDims.sm,
                  children: [
                    ActionChip(
                      label: const Text('Mùng 1'),
                      side: BorderSide.none,
                      onPressed: () => setState(() => _lunarDay = 1),
                    ),
                    ActionChip(
                      label: const Text('Rằm (15)'),
                      side: BorderSide.none,
                      onPressed: () => setState(() => _lunarDay = 15),
                    ),
                  ],
                ),
              ),
            const FieldLabel('Khi gặp tháng nhuận'),
            SegmentedButton<LeapMonthPolicy>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: LeapMonthPolicy.regularOnly,
                  label: Text('Tháng thường'),
                ),
                ButtonSegment(
                  value: LeapMonthPolicy.leapOnly,
                  label: Text('Tháng nhuận'),
                ),
                ButtonSegment(
                  value: LeapMonthPolicy.both,
                  label: Text('Cả hai'),
                ),
              ],
              selected: {_leap},
              onSelectionChanged: (s) => setState(() => _leap = s.first),
            ),
            const FieldLabel('Khi tháng không có ngày này'),
            SegmentedButton<MissingDayPolicy>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: MissingDayPolicy.lastDayOfMonth,
                  label: Text('Ngày cuối tháng'),
                ),
                ButtonSegment(
                  value: MissingDayPolicy.skip,
                  label: Text('Bỏ qua'),
                ),
              ],
              selected: {_missing},
              onSelectionChanged: (s) => setState(() => _missing = s.first),
            ),
            const SizedBox(height: MomentDims.sm),
            Text(
              first == null
                  ? 'Không có lần nhắc nào phù hợp trong thời gian tới.'
                  : 'Lần nhắc đầu tiên: ${formatLongDate(first)}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: first == null
                    ? MomentColors.danger
                    : MomentColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else ...[
            const FieldLabel('Ngày'),
            PickerTile(
              icon: Icons.calendar_today_rounded,
              value:
                  '${formatLongDate(_date)}  ·  ÂL ${lunarShort(lunarOfDate)}',
              onTap: () async {
                final d = await pickDate(context, initial: _date);
                if (d != null) setState(() => _date = d);
              },
            ),
          ],
          const FieldLabel('Giờ'),
          PickerTile(
            icon: Icons.schedule_rounded,
            value: '${two(_time.hour)}:${two(_time.minute)}',
            onTap: () async {
              final t = await pickTime(context, _time);
              if (t != null) setState(() => _time = t);
            },
          ),
          const FieldLabel('Địa điểm'),
          MomentTextField(controller: _location, hint: 'Địa điểm (tùy chọn)'),
          const FieldLabel('Mô tả'),
          MomentTextField(
            controller: _desc,
            hint: 'Mô tả (tùy chọn)',
            maxLines: 3,
          ),
          const FieldLabel('Nhắc trước'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              for (final m in advancePresets)
                FilterChip(
                  label: Text(formatMinutes(m)),
                  selected: _advance.contains(m),
                  side: BorderSide.none,
                  onSelected: (v) =>
                      setState(() => v ? _advance.add(m) : _advance.remove(m)),
                ),
              for (final m in customAdvance)
                FilterChip(
                  label: Text(formatMinutes(m)),
                  selected: true,
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _advance.remove(m)),
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tùy chỉnh'),
                side: BorderSide.none,
                onPressed: _addCustomAdvance,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
