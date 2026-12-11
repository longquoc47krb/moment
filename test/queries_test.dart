import 'package:flutter_test/flutter_test.dart';
import 'package:moment/domain/entities/entities.dart';
import 'package:moment/domain/holidays.dart';
import 'package:moment/domain/queries.dart';

int _id = 0;

TaskWithSubtasks tws(
  String title, {
  DateTime? due,
  DateTime? start,
  bool done = false,
  bool archived = false,
  TaskPriority p = TaskPriority.medium,
  int? cat,
  bool hasTime = false,
}) => TaskWithSubtasks(
  Task(
    id: ++_id,
    title: title,
    description: '',
    notes: '',
    startDate: start,
    dueAt: due,
    hasDueTime: hasTime,
    priority: p,
    categoryId: cat,
    isCompleted: done,
    sortOrder: _id,
    repeat: RepeatRule.none,
    isArchived: archived,
    createdAt: DateTime(2026, 1, 1).add(Duration(minutes: _id)),
  ),
  const [],
);

Reminder rem(String title, DateTime at, {bool done = false}) => Reminder(
  id: ++_id,
  title: title,
  description: '',
  remindAt: at,
  repeat: RepeatRule.none,
  advanceMinutes: const [],
  isCompleted: done,
  leapPolicy: LeapMonthPolicy.regularOnly,
  missingDayPolicy: MissingDayPolicy.lastDayOfMonth,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  final now = DateTime(2026, 12, 11, 10); // Friday

  group('search', () {
    test('ignores Vietnamese diacritics and case', () {
      expect(foldVietnamese('Công Việc Đến Hạn'), 'cong viec den han');
      expect(matchesQuery('cong viec', ['Công việc']), isTrue);
      expect(matchesQuery('DEN', ['đến']), isTrue);
      expect(matchesQuery('xyz', ['Công việc']), isFalse);
      expect(matchesQuery('', ['anything']), isTrue);
    });
  });

  group('task filters', () {
    final all = [
      tws('hôm nay', due: DateTime(2026, 12, 11)),
      tws('ngày mai', due: DateTime(2026, 12, 12)),
      tws('3 ngày nữa', due: DateTime(2026, 12, 14)),
      tws('tuần sau', due: DateTime(2026, 12, 25)),
      tws('quá hạn', due: DateTime(2026, 12, 9)),
      tws('quá hạn đã xong', due: DateTime(2026, 12, 9), done: true),
      tws('xong', due: DateTime(2026, 12, 11), done: true),
      tws('lưu trữ', due: DateTime(2026, 12, 11), archived: true),
      tws('không hạn'),
    ];
    List<String> titles(TaskFilter f, {String q = '', DateTime? day}) =>
        filterTasks(
          all,
          filter: f,
          now: now,
          query: q,
          day: day,
        ).map((e) => e.task.title).toList();

    test('today includes overdue pending, excludes archived', () {
      expect(
        titles(TaskFilter.today),
        unorderedEquals(['hôm nay', 'xong', 'quá hạn']),
      );
    });
    test('tomorrow', () => expect(titles(TaskFilter.tomorrow), ['ngày mai']));
    test('next 7 days starts today and excludes day 8', () {
      expect(
        titles(TaskFilter.next7Days),
        unorderedEquals(['hôm nay', 'ngày mai', '3 ngày nữa', 'xong']),
      );
    });
    test('pending / completed / overdue', () {
      expect(titles(TaskFilter.pending).contains('xong'), isFalse);
      expect(
        titles(TaskFilter.completed),
        unorderedEquals(['xong', 'quá hạn đã xong']),
      );
      expect(titles(TaskFilter.overdue), ['quá hạn']);
    });
    test('all hides archived; archived shows only archived', () {
      expect(titles(TaskFilter.all).contains('lưu trữ'), isFalse);
      expect(titles(TaskFilter.archived), ['lưu trữ']);
    });
    test('selected day overrides today', () {
      expect(titles(TaskFilter.today, day: DateTime(2026, 12, 12)), [
        'ngày mai',
      ]);
    });
    test('query + sort by priority', () {
      final list = [
        tws('a', p: TaskPriority.low),
        tws('b', p: TaskPriority.urgent),
        tws('c', p: TaskPriority.high),
      ];
      final sorted = filterTasks(
        list,
        filter: TaskFilter.all,
        now: now,
        sort: TaskSort.priority,
      );
      expect(sorted.map((e) => e.task.title), ['b', 'c', 'a']);
      expect(
        filterTasks(list, filter: TaskFilter.all, now: now, query: 'B').length,
        1,
      );
    });
    test('date-only deadline is overdue only after the day ends', () {
      final t = tws('x', due: DateTime(2026, 12, 11)).task;
      expect(t.isOverdue(DateTime(2026, 12, 11, 23, 59)), isFalse);
      expect(t.isOverdue(DateTime(2026, 12, 12)), isTrue);
      final timed = tws(
        'y',
        due: DateTime(2026, 12, 11, 9),
        hasTime: true,
      ).task;
      expect(timed.isOverdue(now), isTrue);
    });
    test('multi-day task appears on each day in its range', () {
      final t = tws(
        'dự án',
        start: DateTime(2026, 12, 10),
        due: DateTime(2026, 12, 12),
      ).task;
      expect(taskOnDay(t, DateTime(2026, 12, 11)), isTrue);
      expect(taskOnDay(t, DateTime(2026, 12, 13)), isFalse);
    });
  });

  group('reminder groups', () {
    test('buckets by day and separates completed', () {
      final g = groupReminders([
        rem('quá hạn', DateTime(2026, 12, 10, 9)),
        rem('sớm hơn hôm nay', DateTime(2026, 12, 11, 8)),
        rem('hôm nay', DateTime(2026, 12, 11, 15)),
        rem('mai', DateTime(2026, 12, 12, 9)),
        rem('3 ngày', DateTime(2026, 12, 14, 9)),
        rem('ngày 8', DateTime(2026, 12, 19, 9)),
        rem('xa', DateTime(2027, 3, 1)),
        rem('xong', DateTime(2026, 12, 11, 12), done: true),
      ], now);
      expect(g.overdue.map((r) => r.title), ['quá hạn']);
      expect(g.today.map((r) => r.title), ['sớm hơn hôm nay', 'hôm nay']);
      expect(g.tomorrow.map((r) => r.title), ['mai']);
      expect(g.next7Days.map((r) => r.title), ['3 ngày']);
      expect(g.later.map((r) => r.title), ['ngày 8', 'xa']);
      expect(g.completed.map((r) => r.title), ['xong']);
    });
  });

  group('holidays', () {
    test('solar holidays', () {
      expect(
        holidaysOn(DateTime(2026, 4, 30)).single.name,
        'Ngày Giải phóng miền Nam',
      );
      expect(holidaysOn(DateTime(2026, 9, 2)).single.official, isTrue);
    });
    test('lunar holidays resolve to the right solar dates', () {
      expect(holidaysOn(DateTime(2026, 2, 17)).single.name, 'Tết Nguyên Đán');
      expect(holidaysOn(DateTime(2024, 9, 17)).single.name, 'Tết Trung Thu');
      expect(holidaysOn(DateTime(2025, 9, 6)).single.name, 'Vu Lan');
    });
    test('group toggles', () {
      expect(holidaysOn(DateTime(2024, 9, 17), traditional: false), isEmpty);
      expect(holidaysOn(DateTime(2026, 4, 30), official: false), isEmpty);
    });
    test('a year contains all 4 solar + 7 lunar holidays', () {
      final names = holidaysInYear(2026).map((e) => e.holiday.name).toSet();
      expect(names.length, 11);
    });
  });

  group('calendar day aggregation', () {
    test('lunar personal event repeats yearly on its lunar date', () {
      final memorial = PersonalCalendarEvent(
        id: 1,
        title: 'Giỗ ông',
        note: '',
        date: DateTime(2024, 9, 17), // 15/8/2024
        isLunar: true,
        lunarDay: 15,
        lunarMonth: 8,
        lunarLeap: false,
        repeatYearly: true,
        kind: CalendarEventKind.anniversary,
      );
      expect(personalEventOnDay(memorial, DateTime(2024, 9, 17)), isTrue);
      expect(personalEventOnDay(memorial, DateTime(2025, 10, 6)), isTrue);
      expect(personalEventOnDay(memorial, DateTime(2025, 9, 17)), isFalse);
      expect(
        personalEventOnDay(memorial, DateTime(2023, 9, 29)),
        isFalse,
      ); // before first
    });

    test('items on a day combine all sources', () {
      final items = itemsOnDay(
        DateTime(2026, 12, 11),
        tasks: [
          tws('t', due: DateTime(2026, 12, 11)),
          tws('u'),
        ],
        reminders: [rem('r', DateTime(2026, 12, 11, 9))],
        countdowns: const [],
        events: const [],
      );
      expect(items.tasks.length, 1);
      expect(items.reminders.length, 1);
      expect(items.isEmpty, isFalse);
    });
  });
}
