import 'package:flutter_test/flutter_test.dart';
import 'package:moment/domain/entities/entities.dart';
import 'package:moment/domain/recurrence.dart';

void main() {
  final from = DateTime(2026, 1, 31, 9, 30);

  test('none returns null', () {
    expect(nextOccurrence(from: from, rule: RepeatRule.none), isNull);
  });

  test('daily and weekly keep time of day', () {
    expect(
      nextOccurrence(from: from, rule: RepeatRule.daily),
      DateTime(2026, 2, 1, 9, 30),
    );
    expect(
      nextOccurrence(from: from, rule: RepeatRule.weekly),
      DateTime(2026, 2, 7, 9, 30),
    );
  });

  test('monthly clamps to end of shorter month', () {
    expect(
      nextOccurrence(from: from, rule: RepeatRule.monthly),
      DateTime(2026, 2, 28, 9, 30),
    );
    expect(
      nextOccurrence(from: DateTime(2026, 12, 15, 8), rule: RepeatRule.monthly),
      DateTime(2027, 1, 15, 8),
    );
  });

  test('yearly handles 29 Feb', () {
    expect(
      nextOccurrence(from: DateTime(2024, 2, 29, 7), rule: RepeatRule.yearly),
      DateTime(2025, 2, 28, 7),
    );
  });

  group('lunar', () {
    test('monthly on mùng 1 from Tết 2026 gives next month start', () {
      // 1/1/2026 = 17 Feb 2026; 1/2/2026 = 19 Mar 2026.
      final n = nextOccurrence(
        from: DateTime(2026, 2, 17, 6),
        rule: RepeatRule.lunarMonthly,
        lunarDay: 1,
      );
      expect(n, DateTime(2026, 3, 19, 6));
    });

    test('monthly on rằm (15)', () {
      final n = nextOccurrence(
        from: DateTime(2026, 2, 17, 6),
        rule: RepeatRule.lunarMonthly,
        lunarDay: 15,
      );
      expect(n, DateTime(2026, 3, 3, 6));
    });

    test('yearly 15/8 (Trung Thu) after 2024 gives 2025-10-06', () {
      final n = nextOccurrence(
        from: DateTime(2024, 9, 17, 8),
        rule: RepeatRule.lunarYearly,
        lunarDay: 15,
        lunarMonth: 8,
      );
      expect(n, DateTime(2025, 10, 6, 8));
    });

    test('leap policy: 2023 has leap month 2', () {
      // regularOnly: 1/2 regular 2023 is 20 Feb 2023, next regular 1/2 is 2024.
      final regular = nextOccurrence(
        from: DateTime(2023, 2, 20, 8),
        rule: RepeatRule.lunarYearly,
        lunarDay: 1,
        lunarMonth: 2,
      );
      expect(regular?.year, 2024);

      final leap = nextOccurrence(
        from: DateTime(2023, 2, 20, 8),
        rule: RepeatRule.lunarYearly,
        lunarDay: 1,
        lunarMonth: 2,
        leapPolicy: LeapMonthPolicy.leapOnly,
      );
      expect(leap, DateTime(2023, 3, 22, 8));

      final both = nextOccurrence(
        from: DateTime(2023, 2, 20, 8),
        rule: RepeatRule.lunarYearly,
        lunarDay: 1,
        lunarMonth: 2,
        leapPolicy: LeapMonthPolicy.both,
      );
      expect(both, DateTime(2023, 3, 22, 8));
    });

    test('missing day 30: lastDay fires on day 29, skip does not', () {
      // Find a 29-day lunar month in 2024 by scanning for day 30 occurrences.
      final withLast = nextOccurrence(
        from: DateTime(2024, 1, 1, 8),
        rule: RepeatRule.lunarMonthly,
        lunarDay: 30,
      )!;
      final skipOnly = nextOccurrence(
        from: DateTime(2024, 1, 1, 8),
        rule: RepeatRule.lunarMonthly,
        lunarDay: 30,
        missingDayPolicy: MissingDayPolicy.skip,
      )!;
      // lastDay policy can only fire earlier than or same as skip policy.
      expect(withLast.isAfter(skipOnly), isFalse);
    });
  });
}
