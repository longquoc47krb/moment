import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/emoji.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass.dart';
import '../../domain/holidays.dart';
import '../../domain/lunar/lunar_calendar.dart';
import '../../domain/queries.dart';

/// Search holidays by name, or look up a lunar date. Returns the solar date
/// to jump to.
Future<DateTime?> showCalendarSearch(
  BuildContext context, {
  required int year,
  required bool official,
  required bool traditional,
}) {
  return GlassBottomSheet.show<DateTime>(
    context,
    title: 'Tìm trên lịch',
    child: _SearchBody(
      year: year,
      official: official,
      traditional: traditional,
    ),
  );
}

class _SearchBody extends StatefulWidget {
  const _SearchBody({
    required this.year,
    required this.official,
    required this.traditional,
  });
  final int year;
  final bool official;
  final bool traditional;

  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  bool _byLunar = false;
  final _query = TextEditingController();
  late int _day, _month, _year;
  bool _leap = false;

  @override
  void initState() {
    super.initState();
    final l = LunarCalendar.solarToLunar(DateTime.now());
    _day = l.day;
    _month = l.month;
    _year = widget.year;
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Ngày lễ')),
            ButtonSegment(value: true, label: Text('Ngày âm lịch')),
          ],
          selected: {_byLunar},
          onSelectionChanged: (s) => setState(() => _byLunar = s.first),
        ),
        const SizedBox(height: MomentDims.md),
        if (_byLunar) _lunarSearch(context) else _holidaySearch(context),
      ],
    );
  }

  Widget _holidaySearch(BuildContext context) {
    final all = [
      ...holidaysInYear(
        widget.year,
        official: widget.official,
        traditional: widget.traditional,
      ),
      ...holidaysInYear(
        widget.year + 1,
        official: widget.official,
        traditional: widget.traditional,
      ),
    ];
    final results = all
        .where((e) => matchesQuery(_query.text, [e.holiday.name]))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _query,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Tên ngày lễ (vd: Trung Thu)',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: MomentDims.sm),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.4,
          ),
          child: results.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(MomentDims.md),
                  child: Text('Không tìm thấy ngày lễ.'),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: results.length,
                  itemBuilder: (_, i) {
                    final r = results[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const EmojiIcon(Emoji.flag, size: 28),
                      title: Text(r.holiday.name),
                      subtitle: Text(
                        '${formatLongDate(r.date)} · ÂL ${lunarShort(LunarCalendar.solarToLunar(r.date))}',
                      ),
                      onTap: () => Navigator.pop(context, r.date),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _lunarSearch(BuildContext context) {
    final leapMonth = LunarCalendar.leapMonthOf(_year);
    final canLeap = leapMonth == _month;
    if (!canLeap) _leap = false;
    final solar = LunarCalendar.lunarToSolar(
      _day,
      _month,
      _year,
      isLeapMonth: _leap,
    );
    final thisYear = DateTime.now().year;

    Widget dd(String label, int value, List<int> items, ValueChanged<int> on) =>
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(labelText: label),
            items: [
              for (final i in items)
                DropdownMenuItem(value: i, child: Text('$i')),
            ],
            onChanged: (v) => setState(() => on(v!)),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            dd('Ngày', _day, [
              for (var i = 1; i <= 30; i++) i,
            ], (v) => _day = v),
            const SizedBox(width: MomentDims.sm),
            dd('Tháng', _month, [
              for (var i = 1; i <= 12; i++) i,
            ], (v) => _month = v),
            const SizedBox(width: MomentDims.sm),
            dd('Năm', _year, [
              for (var y = thisYear - 100; y <= thisYear + 50; y++) y,
            ], (v) => _year = v),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tháng nhuận'),
          value: _leap,
          onChanged: canLeap ? (v) => setState(() => _leap = v) : null,
        ),
        Text(
          solar == null
              ? 'Ngày âm này không tồn tại.'
              : 'Dương lịch: ${formatLongDate(solar)}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: MomentDims.md),
        PrimaryButton(
          label: 'Đi tới ngày này',
          onPressed: solar == null ? null : () => Navigator.pop(context, solar),
        ),
      ],
    );
  }
}
