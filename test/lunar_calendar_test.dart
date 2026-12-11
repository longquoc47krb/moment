import 'package:flutter_test/flutter_test.dart';
import 'package:moment/domain/lunar/lunar_calendar.dart';

LunarDate l(int d, int m, int y, [bool leap = false]) =>
    LunarDate(day: d, month: m, year: y, isLeapMonth: leap);

void main() {
  group('solar → lunar (known Vietnamese dates)', () {
    test('Tết (mùng 1 tháng Giêng) of recent years', () {
      expect(LunarCalendar.solarToLunar(DateTime(2023, 1, 22)), l(1, 1, 2023));
      expect(LunarCalendar.solarToLunar(DateTime(2024, 2, 10)), l(1, 1, 2024));
      expect(LunarCalendar.solarToLunar(DateTime(2025, 1, 29)), l(1, 1, 2025));
      expect(LunarCalendar.solarToLunar(DateTime(2026, 2, 17)), l(1, 1, 2026));
    });

    test('day before Tết is the last day of month 12 of previous year', () {
      final d = LunarCalendar.solarToLunar(DateTime(2024, 2, 9));
      expect(d.month, 12);
      expect(d.year, 2023);
      expect(d.day, anyOf(29, 30));
    });

    test('Tết Trung Thu (15/8)', () {
      expect(LunarCalendar.solarToLunar(DateTime(2024, 9, 17)), l(15, 8, 2024));
      expect(LunarCalendar.solarToLunar(DateTime(2025, 10, 6)), l(15, 8, 2025));
    });

    test('2000-01-01 is 25/11 of lunar 1999', () {
      expect(LunarCalendar.solarToLunar(DateTime(2000, 1, 1)), l(25, 11, 1999));
    });
  });

  group('leap months', () {
    test('2023 has leap month 2', () {
      expect(LunarCalendar.leapMonthOf(2023), 2);
      // Regular month 2 starts 20/2, leap month 2 starts 22/3.
      expect(LunarCalendar.solarToLunar(DateTime(2023, 2, 20)), l(1, 2, 2023));
      expect(
        LunarCalendar.solarToLunar(DateTime(2023, 3, 22)),
        l(1, 2, 2023, true),
      );
      expect(LunarCalendar.solarToLunar(DateTime(2023, 4, 20)), l(1, 3, 2023));
    });

    test('2025 has leap month 6', () {
      expect(LunarCalendar.leapMonthOf(2025), 6);
      // Leap month 6 runs 25/7 – 22/8/2025; Vu Lan (15/7) is 6/9/2025.
      expect(
        LunarCalendar.solarToLunar(DateTime(2025, 7, 25)),
        l(1, 6, 2025, true),
      );
      expect(LunarCalendar.solarToLunar(DateTime(2025, 8, 23)), l(1, 7, 2025));
      expect(LunarCalendar.solarToLunar(DateTime(2025, 9, 6)), l(15, 7, 2025));
    });

    test('years without leap month', () {
      expect(LunarCalendar.leapMonthOf(2024), isNull);
      expect(LunarCalendar.leapMonthOf(2026), isNull);
    });

    test('non-existent leap month returns null', () {
      expect(LunarCalendar.lunarToSolar(1, 3, 2023, isLeapMonth: true), isNull);
      expect(LunarCalendar.lunarToSolar(1, 2, 2024, isLeapMonth: true), isNull);
    });
  });

  group('lunar → solar', () {
    test('known dates', () {
      expect(LunarCalendar.lunarToSolar(1, 1, 2026), DateTime(2026, 2, 17));
      expect(LunarCalendar.lunarToSolar(15, 8, 2024), DateTime(2024, 9, 17));
      expect(
        LunarCalendar.lunarToSolar(1, 2, 2023, isLeapMonth: true),
        DateTime(2023, 3, 22),
      );
    });

    test('invalid inputs return null', () {
      expect(LunarCalendar.lunarToSolar(0, 1, 2024), isNull);
      expect(LunarCalendar.lunarToSolar(31, 1, 2024), isNull);
      expect(LunarCalendar.lunarToSolar(1, 13, 2024), isNull);
    });

    test('day 30 of a 29-day month does not exist', () {
      var found = 0;
      for (var m = 1; m <= 12; m++) {
        final days = LunarCalendar.daysInLunarMonth(m, 2024)!;
        if (days == 29) {
          expect(LunarCalendar.lunarToSolar(30, m, 2024), isNull);
          found++;
        }
      }
      expect(found, greaterThan(0));
    });
  });

  group('round trip over many years', () {
    test('every day 1990-2060 converts back to itself', () {
      var d = DateTime(1990, 1, 1);
      final end = DateTime(2060, 12, 31);
      while (!d.isAfter(end)) {
        final lunar = LunarCalendar.solarToLunar(d);
        final back = LunarCalendar.lunarToSolar(
          lunar.day,
          lunar.month,
          lunar.year,
          isLeapMonth: lunar.isLeapMonth,
        );
        expect(back, d, reason: '$d -> $lunar');
        d = DateTime(d.year, d.month, d.day + 1);
      }
    });

    test('month lengths are always 29 or 30 and months run 1..12', () {
      var d = DateTime(2000, 1, 1);
      LunarDate? prev;
      for (var i = 0; i < 365 * 30; i++) {
        final cur = LunarCalendar.solarToLunar(d);
        expect(cur.day, inInclusiveRange(1, 30));
        expect(cur.month, inInclusiveRange(1, 12));
        if (prev != null && cur.day != 1) {
          expect(cur.day, prev.day + 1, reason: '$d');
        }
        prev = cur;
        d = DateTime(d.year, d.month, d.day + 1);
      }
    });
  });

  group('Can Chi', () {
    test('year', () {
      expect(LunarCalendar.yearCanChi(2024), 'Giáp Thìn');
      expect(LunarCalendar.yearCanChi(2025), 'Ất Tỵ');
      expect(LunarCalendar.yearCanChi(2026), 'Bính Ngọ');
    });

    test('day: mùng 1 Tết 2024 is a Giáp Thìn day', () {
      expect(LunarCalendar.dayCanChi(DateTime(2024, 2, 10)), 'Giáp Thìn');
    });

    test('month: tháng Giêng 2024 is Bính Dần', () {
      expect(LunarCalendar.monthCanChi(l(1, 1, 2024)), 'Bính Dần');
    });
  });

  group('solar terms', () {
    test('24 distinct terms occur in a year', () {
      final found = <String>{};
      var d = DateTime(2025, 1, 1);
      for (var i = 0; i < 366; i++) {
        final t = LunarCalendar.solarTermStartingOn(d);
        if (t != null) found.add(t);
        d = DateTime(d.year, d.month, d.day + 1);
      }
      expect(found.length, 24);
    });

    test('solstices and equinoxes fall on the expected dates (2024)', () {
      expect(
        LunarCalendar.solarTermStartingOn(DateTime(2024, 3, 20)),
        'Xuân phân',
      );
      expect(
        LunarCalendar.solarTermStartingOn(DateTime(2024, 6, 21)),
        'Hạ chí',
      );
      expect(
        LunarCalendar.solarTermStartingOn(DateTime(2024, 12, 21)),
        'Đông chí',
      );
    });
  });
}
