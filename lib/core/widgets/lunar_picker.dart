import 'package:flutter/material.dart';

import '../../domain/lunar/lunar_calendar.dart';
import '../format.dart';
import '../theme/moment_tokens.dart';
import 'buttons.dart';
import 'glass.dart';

class LunarPick {
  const LunarPick({required this.lunar, required this.solar});
  final LunarDate lunar;
  final DateTime solar;
}

/// Bottom sheet to choose a Vietnamese lunar date. Shows the matching solar
/// date live and rejects dates that do not exist (e.g. day 30 of a 29-day
/// month, or a leap month in a year that has none).
Future<LunarPick?> showLunarDatePicker(
  BuildContext context, {
  required DateTime initialSolar,
  bool askYear = true,
}) {
  return GlassBottomSheet.show<LunarPick>(
    context,
    title: 'Chọn ngày âm lịch',
    child: _LunarPickerBody(initialSolar: initialSolar, askYear: askYear),
  );
}

class _LunarPickerBody extends StatefulWidget {
  const _LunarPickerBody({required this.initialSolar, required this.askYear});
  final DateTime initialSolar;
  final bool askYear;

  @override
  State<_LunarPickerBody> createState() => _LunarPickerBodyState();
}

class _LunarPickerBodyState extends State<_LunarPickerBody> {
  late int day, month, year;
  late bool leap;

  @override
  void initState() {
    super.initState();
    final l = LunarCalendar.solarToLunar(widget.initialSolar);
    day = l.day;
    month = l.month;
    year = l.year;
    leap = l.isLeapMonth;
  }

  DateTime? get solar =>
      LunarCalendar.lunarToSolar(day, month, year, isLeapMonth: leap);

  @override
  Widget build(BuildContext context) {
    final leapMonth = LunarCalendar.leapMonthOf(year);
    // Keep the leap switch consistent with the chosen month/year.
    final canLeap = leapMonth == month;
    if (!canLeap && leap) leap = false;
    final result = solar;
    final thisYear = DateTime.now().year;

    Widget dropdown<T>(
      String label,
      T value,
      List<T> items,
      String Function(T) text,
      ValueChanged<T> onChanged,
    ) {
      return Expanded(
        child: DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final i in items)
              DropdownMenuItem(value: i, child: Text(text(i))),
          ],
          onChanged: (v) => setState(() => onChanged(v as T)),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            dropdown<int>(
              'Ngày',
              day,
              [for (var i = 1; i <= 30; i++) i],
              (v) => '$v',
              (v) => day = v,
            ),
            const SizedBox(width: MomentDims.sm),
            dropdown<int>(
              'Tháng',
              month,
              [for (var i = 1; i <= 12; i++) i],
              (v) => '$v',
              (v) => month = v,
            ),
            if (widget.askYear) ...[
              const SizedBox(width: MomentDims.sm),
              dropdown<int>(
                'Năm',
                year,
                [for (var y = thisYear - 100; y <= thisYear + 50; y++) y],
                (v) => '$v',
                (v) => year = v,
              ),
            ],
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tháng nhuận'),
          subtitle: Text(
            canLeap
                ? 'Năm $year có tháng $month nhuận'
                : leapMonth == null
                ? 'Năm $year không có tháng nhuận'
                : 'Năm $year nhuận tháng $leapMonth',
          ),
          value: leap,
          onChanged: canLeap ? (v) => setState(() => leap = v) : null,
        ),
        const SizedBox(height: MomentDims.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(MomentDims.md),
          decoration: BoxDecoration(
            color: (result == null ? MomentColors.danger : MomentColors.primary)
                .withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(MomentDims.inputRadius),
          ),
          child: Text(
            result == null
                ? 'Ngày âm này không tồn tại (tháng chỉ có 29 ngày hoặc không nhuận).'
                : 'Dương lịch: ${formatLongDate(result)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: MomentDims.md),
        PrimaryButton(
          label: 'Chọn',
          onPressed: result == null
              ? null
              : () => Navigator.pop(
                  context,
                  LunarPick(
                    lunar: LunarDate(
                      day: day,
                      month: month,
                      year: year,
                      isLeapMonth: leap,
                    ),
                    solar: result,
                  ),
                ),
        ),
      ],
    );
  }
}
