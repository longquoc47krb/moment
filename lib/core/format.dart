import 'package:intl/intl.dart';

import '../domain/lunar/lunar_calendar.dart';

String two(int v) => v.toString().padLeft(2, '0');

String formatDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

String formatTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

String formatDateTime(DateTime d) => '${formatTime(d)} · ${formatDate(d)}';

/// "Thứ Sáu, 11/12/2026".
String formatLongDate(DateTime d) =>
    '${LunarCalendar.weekdayName(d)}, ${formatDate(d)}';

/// Short weekday for headers: T2..T7, CN.
String weekdayShort(int weekday) =>
    weekday == DateTime.sunday ? 'CN' : 'T${weekday + 1}';

/// "2/11" for a lunar date, with "N" suffix for leap months.
String lunarShort(LunarDate l) =>
    '${l.day}/${l.month}${l.isLeapMonth ? 'N' : ''}';

/// "2 tháng Một năm Bính Ngọ" style, with leap marker.
String lunarLong(LunarDate l) =>
    '${l.day} ${LunarCalendar.lunarMonthName(l.month, leap: l.isLeapMonth).toLowerCase()}'
    ' năm ${LunarCalendar.yearCanChi(l.year)}';

String monthYear(DateTime d) => 'Tháng ${d.month}, ${d.year}';

/// Human readable minutes: 5 phút, 1 giờ, 1 ngày...
String formatMinutes(int minutes) {
  if (minutes % 1440 == 0) return '${minutes ~/ 1440} ngày';
  if (minutes % 60 == 0) return '${minutes ~/ 60} giờ';
  return '$minutes phút';
}

final _plain = NumberFormat.decimalPattern('vi');
String formatInt(int v) => _plain.format(v);
