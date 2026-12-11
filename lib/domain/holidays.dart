import 'lunar/lunar_calendar.dart';

class Holiday {
  const Holiday(this.name, {required this.official});
  final String name;

  /// Official public holiday vs. traditional observance.
  final bool official;
}

class _SolarHoliday {
  const _SolarHoliday(this.day, this.month, this.name, this.official);
  final int day;
  final int month;
  final String name;
  final bool official;
}

class _LunarHoliday {
  const _LunarHoliday(this.day, this.month, this.name, this.official);
  final int day;
  final int month;
  final String name;
  final bool official;
}

const _solar = [
  _SolarHoliday(1, 1, 'Tết Dương lịch', true),
  _SolarHoliday(30, 4, 'Ngày Giải phóng miền Nam', true),
  _SolarHoliday(1, 5, 'Ngày Quốc tế Lao động', true),
  _SolarHoliday(2, 9, 'Ngày Quốc khánh', true),
];

const _lunar = [
  _LunarHoliday(1, 1, 'Tết Nguyên Đán', true),
  _LunarHoliday(15, 1, 'Rằm tháng Giêng', false),
  _LunarHoliday(10, 3, 'Giỗ Tổ Hùng Vương', true),
  _LunarHoliday(5, 5, 'Tết Đoan Ngọ', false),
  _LunarHoliday(15, 7, 'Vu Lan', false),
  _LunarHoliday(15, 8, 'Tết Trung Thu', false),
  _LunarHoliday(23, 12, 'Ông Công Ông Táo', false),
];

/// Holidays falling on [date]. Only the observance date itself is marked;
/// government-announced substitute days off are not inferred.
List<Holiday> holidaysOn(
  DateTime date, {
  bool official = true,
  bool traditional = true,
}) {
  final result = <Holiday>[];
  for (final h in _solar) {
    if (h.day == date.day && h.month == date.month) {
      if (h.official ? official : traditional) {
        result.add(Holiday(h.name, official: h.official));
      }
    }
  }
  final l = LunarCalendar.solarToLunar(date);
  if (!l.isLeapMonth) {
    for (final h in _lunar) {
      if (h.day == l.day && h.month == l.month) {
        if (h.official ? official : traditional) {
          result.add(Holiday(h.name, official: h.official));
        }
      }
    }
  }
  return result;
}

/// All holidays in [year] whose name contains [query] (diacritic-insensitive
/// matching is done by the caller). Used for "search holidays".
List<({DateTime date, Holiday holiday})> holidaysInYear(
  int year, {
  bool official = true,
  bool traditional = true,
}) {
  final out = <({DateTime date, Holiday holiday})>[];
  var d = DateTime(year, 1, 1);
  while (d.year == year) {
    for (final h in holidaysOn(
      d,
      official: official,
      traditional: traditional,
    )) {
      out.add((date: d, holiday: h));
    }
    d = DateTime(d.year, d.month, d.day + 1);
  }
  return out;
}
