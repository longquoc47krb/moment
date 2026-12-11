import 'entities/entities.dart';
import 'lunar/lunar_calendar.dart';

/// Computes the next occurrence of a repeating item. Pure and unit-tested.
///
/// The result is strictly after [from] (by calendar day, for lunar rules) and
/// keeps [from]'s time of day. Returns null for [RepeatRule.none] or if no
/// occurrence exists within the search horizon.
DateTime? nextOccurrence({
  required DateTime from,
  required RepeatRule rule,
  int? lunarDay,
  int? lunarMonth,
  LeapMonthPolicy leapPolicy = LeapMonthPolicy.regularOnly,
  MissingDayPolicy missingDayPolicy = MissingDayPolicy.lastDayOfMonth,
}) {
  switch (rule) {
    case RepeatRule.none:
      return null;
    case RepeatRule.daily:
      return _at(from, from.year, from.month, from.day + 1);
    case RepeatRule.weekly:
      return _at(from, from.year, from.month, from.day + 7);
    case RepeatRule.monthly:
      return _addMonthsClamped(from, 1);
    case RepeatRule.yearly:
      return _addMonthsClamped(from, 12);
    case RepeatRule.lunarMonthly:
      if (lunarDay == null) return null;
      return _nextLunar(
        from,
        day: lunarDay,
        month: null,
        leap: leapPolicy,
        missing: missingDayPolicy,
        maxDays: 366 * 20,
      );
    case RepeatRule.lunarYearly:
      if (lunarDay == null || lunarMonth == null) return null;
      return _nextLunar(
        from,
        day: lunarDay,
        month: lunarMonth,
        leap: leapPolicy,
        missing: missingDayPolicy,
        // A leap month recurs only every ~2-19 years.
        maxDays: 366 * 40,
      );
  }
}

DateTime _at(DateTime time, int y, int m, int d) =>
    DateTime(y, m, d, time.hour, time.minute, time.second);

DateTime _addMonthsClamped(DateTime from, int months) {
  final total = from.year * 12 + (from.month - 1) + months;
  final y = total ~/ 12;
  final m = total % 12 + 1;
  final lastDay = DateTime(y, m + 1, 0).day;
  final d = from.day > lastDay ? lastDay : from.day;
  return _at(from, y, m, d);
}

DateTime? _nextLunar(
  DateTime from, {
  required int day,
  required int? month,
  required LeapMonthPolicy leap,
  required MissingDayPolicy missing,
  required int maxDays,
}) {
  var cursor = DateTime(from.year, from.month, from.day);
  for (var i = 0; i < maxDays; i++) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    final l = LunarCalendar.solarToLunar(cursor);
    if (month != null && l.month != month) continue;
    final leapOk = switch (leap) {
      LeapMonthPolicy.regularOnly => !l.isLeapMonth,
      LeapMonthPolicy.leapOnly => l.isLeapMonth,
      LeapMonthPolicy.both => true,
    };
    if (!leapOk) continue;

    var match = l.day == day;
    if (!match &&
        missing == MissingDayPolicy.lastDayOfMonth &&
        day == 30 &&
        l.day == 29) {
      // Month has only 29 days: the last day stands in for day 30.
      final next = LunarCalendar.solarToLunar(
        DateTime(cursor.year, cursor.month, cursor.day + 1),
      );
      match = next.day == 1;
    }
    if (match) return _at(from, cursor.year, cursor.month, cursor.day);
  }
  return null;
}
