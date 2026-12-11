import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/lunar_picker.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';

/// Create or edit a personal calendar event (birthday, memorial day...).
Future<void> showPersonalEventSheet(
  BuildContext context, {
  PersonalCalendarEvent? event,
  required DateTime date,
}) {
  return GlassBottomSheet.show<void>(
    context,
    title: event == null ? 'Thêm sự kiện lịch' : 'Sửa sự kiện lịch',
    child: _EventForm(event: event, date: date),
  );
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({required this.event, required this.date});
  final PersonalCalendarEvent? event;
  final DateTime date;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late DateTime _date;
  late bool _isLunar;
  late bool _repeat;
  late CalendarEventKind _kind;
  LunarDate? _lunar;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _title = TextEditingController(text: e?.title ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _date = e?.date ?? widget.date;
    _isLunar = e?.isLunar ?? false;
    _repeat = e?.repeatYearly ?? true;
    _kind = e?.kind ?? CalendarEventKind.personal;
    if (e != null && e.isLunar && e.lunarDay != null) {
      _lunar = LunarDate(
        day: e.lunarDay!,
        month: e.lunarMonth!,
        year: LunarCalendar.solarToLunar(e.date).year,
        isLeapMonth: e.lunarLeap,
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Vui lòng nhập tên sự kiện');
      return;
    }
    final lunar = _isLunar
        ? (_lunar ?? LunarCalendar.solarToLunar(_date))
        : null;
    final e = PersonalCalendarEvent(
      id: widget.event?.id ?? 0,
      title: title,
      note: _note.text.trim(),
      date: DateTime(_date.year, _date.month, _date.day),
      isLunar: _isLunar,
      lunarDay: lunar?.day,
      lunarMonth: lunar?.month,
      lunarLeap: lunar?.isLeapMonth ?? false,
      repeatYearly: _repeat,
      kind: _kind,
    );
    await ref.read(calendarEventRepositoryProvider).save(e);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(
      context,
      title: 'Xóa sự kiện?',
      message: '"${widget.event!.title}" sẽ bị xóa.',
    );
    if (!ok || !mounted) return;
    await ref.read(calendarEventRepositoryProvider).delete(widget.event!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final lunarOfDate = LunarCalendar.solarToLunar(_date);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _title,
          autofocus: widget.event == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Tên sự kiện (sinh nhật, ngày giỗ…)',
            errorText: _error,
          ),
        ),
        const SizedBox(height: MomentDims.sm),
        ChoiceChips<CalendarEventKind>(
          options: CalendarEventKind.values,
          selected: _kind,
          onSelected: (k) => setState(() => _kind = k),
          labelOf: (k) =>
              k == CalendarEventKind.personal ? 'Cá nhân' : 'Ngày kỷ niệm',
        ),
        const SizedBox(height: MomentDims.sm),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Dương lịch')),
            ButtonSegment(value: true, label: Text('Âm lịch')),
          ],
          selected: {_isLunar},
          onSelectionChanged: (s) => setState(() {
            _isLunar = s.first;
            if (_isLunar) _lunar = LunarCalendar.solarToLunar(_date);
          }),
        ),
        const SizedBox(height: MomentDims.sm),
        if (_isLunar)
          PickerTile(
            icon: Icons.nightlight_round,
            value:
                'Âm lịch: ${lunarLong(_lunar ?? lunarOfDate)}\nDương lịch: ${formatLongDate(_date)}',
            onTap: () async {
              final r = await showLunarDatePicker(context, initialSolar: _date);
              if (r != null) {
                setState(() {
                  _lunar = r.lunar;
                  _date = r.solar;
                });
              }
            },
          )
        else
          PickerTile(
            icon: Icons.calendar_today_rounded,
            value: '${formatLongDate(_date)}  ·  ÂL ${lunarShort(lunarOfDate)}',
            onTap: () async {
              final d = await pickDate(context, initial: _date);
              if (d != null) setState(() => _date = d);
            },
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            _isLunar ? 'Lặp lại hàng năm theo âm lịch' : 'Lặp lại hàng năm',
          ),
          value: _repeat,
          onChanged: (v) => setState(() => _repeat = v),
        ),
        TextField(
          controller: _note,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Ghi chú (tùy chọn)'),
        ),
        const SizedBox(height: MomentDims.md),
        PrimaryButton(label: 'Lưu', onPressed: _save),
        if (widget.event != null) ...[
          const SizedBox(height: MomentDims.sm),
          SecondaryButton(
            label: 'Xóa sự kiện',
            icon: Icons.delete_outline_rounded,
            destructive: true,
            onPressed: _delete,
          ),
        ],
      ],
    );
  }
}
