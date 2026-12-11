import 'entities/entities.dart';
import 'holidays.dart';
import 'lunar/lunar_calendar.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ---- Vietnamese-insensitive search ---------------------------------------

const _diacriticGroups = {
  'a': 'àáảãạăằắẳẵặâầấẩẫậ',
  'e': 'èéẻẽẹêềếểễệ',
  'i': 'ìíỉĩị',
  'o': 'òóỏõọôồốổỗộơờớởỡợ',
  'u': 'ùúủũụưừứửữự',
  'y': 'ỳýỷỹỵ',
  'd': 'đ',
};

final Map<String, String> _foldMap = {
  for (final e in _diacriticGroups.entries)
    for (final ch in e.value.split('')) ch: e.key,
};

/// Lower-cases and strips Vietnamese diacritics so "cong viec" matches
/// "Công việc".
String foldVietnamese(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    b.write(_foldMap[ch] ?? ch);
  }
  return b.toString();
}

bool matchesQuery(String query, Iterable<String> fields) {
  final q = foldVietnamese(query.trim());
  if (q.isEmpty) return true;
  return fields.any((f) => foldVietnamese(f).contains(q));
}

// ---- Tasks ----------------------------------------------------------------

enum TaskFilter {
  today,
  tomorrow,
  next7Days,
  all,
  pending,
  completed,
  overdue,
  archived,
}

enum TaskSort { manual, deadline, priority, created }

/// Does [t] belong on calendar day [day]?
bool taskOnDay(Task t, DateTime day) {
  final d = dateOnly(day);
  final due = t.dueAt == null ? null : dateOnly(t.dueAt!);
  final start = t.startDate == null ? null : dateOnly(t.startDate!);
  if (due != null && due == d) return true;
  if (start != null && start == d) return true;
  if (start != null && due != null) {
    return !d.isBefore(start) && !d.isAfter(due);
  }
  return false;
}

List<TaskWithSubtasks> filterTasks(
  List<TaskWithSubtasks> all, {
  required TaskFilter filter,
  required DateTime now,
  String query = '',
  TaskSort sort = TaskSort.manual,
  DateTime? day,
  int? categoryId,
}) {
  final today = dateOnly(now);
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  final in7 = DateTime(today.year, today.month, today.day + 7);

  bool inFilter(Task t) {
    if (filter == TaskFilter.archived) return t.isArchived;
    if (t.isArchived) return false;
    if (day != null && filter == TaskFilter.today) return taskOnDay(t, day);
    switch (filter) {
      case TaskFilter.today:
        return taskOnDay(t, today) || t.isOverdue(now);
      case TaskFilter.tomorrow:
        return taskOnDay(t, tomorrow);
      case TaskFilter.next7Days:
        return t.dueAt != null &&
            !dateOnly(t.dueAt!).isBefore(today) &&
            dateOnly(t.dueAt!).isBefore(in7);
      case TaskFilter.all:
        return true;
      case TaskFilter.pending:
        return !t.isCompleted;
      case TaskFilter.completed:
        return t.isCompleted;
      case TaskFilter.overdue:
        return t.isOverdue(now);
      case TaskFilter.archived:
        return false;
    }
  }

  final result = all.where((e) {
    final t = e.task;
    if (!inFilter(t)) return false;
    if (categoryId != null && t.categoryId != categoryId) return false;
    return matchesQuery(query, [
      t.title,
      t.description,
      t.notes,
      ...e.subtasks.map((s) => s.title),
    ]);
  }).toList();

  int cmpDue(TaskWithSubtasks a, TaskWithSubtasks b) {
    final x = a.task.dueAt, y = b.task.dueAt;
    if (x == null && y == null) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return x.compareTo(y);
  }

  switch (sort) {
    case TaskSort.manual:
      break; // repository already orders by sortOrder
    case TaskSort.deadline:
      result.sort(cmpDue);
    case TaskSort.priority:
      result.sort((a, b) {
        final c = b.task.priority.index.compareTo(a.task.priority.index);
        return c != 0 ? c : cmpDue(a, b);
      });
    case TaskSort.created:
      result.sort((a, b) => b.task.createdAt.compareTo(a.task.createdAt));
  }
  return result;
}

// ---- Countdowns -----------------------------------------------------------

List<Countdown> filterCountdowns(
  List<Countdown> all, {
  String query = '',
  int? categoryId,
  bool archived = false,
}) => all
    .where(
      (c) =>
          c.isArchived == archived &&
          (categoryId == null || c.categoryId == categoryId) &&
          matchesQuery(query, [c.title, c.description]),
    )
    .toList();

// ---- Reminders ------------------------------------------------------------

class ReminderGroups {
  const ReminderGroups({
    required this.overdue,
    required this.today,
    required this.tomorrow,
    required this.next7Days,
    required this.later,
    required this.completed,
  });

  final List<Reminder> overdue;
  final List<Reminder> today;
  final List<Reminder> tomorrow;
  final List<Reminder> next7Days;
  final List<Reminder> later;
  final List<Reminder> completed;

  bool get isEmpty =>
      overdue.isEmpty &&
      today.isEmpty &&
      tomorrow.isEmpty &&
      next7Days.isEmpty &&
      later.isEmpty &&
      completed.isEmpty;
}

ReminderGroups groupReminders(
  List<Reminder> all,
  DateTime now, {
  String query = '',
}) {
  final today = dateOnly(now);
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  final dayAfter = DateTime(today.year, today.month, today.day + 2);
  final in8 = DateTime(today.year, today.month, today.day + 8);

  final overdue = <Reminder>[], t = <Reminder>[], tm = <Reminder>[];
  final n7 = <Reminder>[], later = <Reminder>[], done = <Reminder>[];

  final sorted = [...all]..sort((a, b) => a.remindAt.compareTo(b.remindAt));
  for (final r in sorted) {
    if (!matchesQuery(query, [r.title, r.description, r.location ?? ''])) {
      continue;
    }
    if (r.isCompleted) {
      done.add(r);
      continue;
    }
    final d = dateOnly(r.remindAt);
    if (r.remindAt.isBefore(now) && d.isBefore(today)) {
      overdue.add(r);
    } else if (d == today) {
      t.add(r);
    } else if (d == tomorrow) {
      tm.add(r);
    } else if (!d.isBefore(dayAfter) && d.isBefore(in8)) {
      n7.add(r);
    } else {
      later.add(r);
    }
  }
  return ReminderGroups(
    overdue: overdue,
    today: t,
    tomorrow: tm,
    next7Days: n7,
    later: later,
    completed: done.reversed.toList(),
  );
}

// ---- Calendar day aggregation -------------------------------------------

bool personalEventOnDay(PersonalCalendarEvent e, DateTime day) {
  final d = dateOnly(day);
  final first = dateOnly(e.date);
  if (d.isBefore(first)) return false;
  if (e.isLunar && e.lunarDay != null && e.lunarMonth != null) {
    final l = LunarCalendar.solarToLunar(d);
    final matches =
        l.day == e.lunarDay &&
        l.month == e.lunarMonth &&
        l.isLeapMonth == e.lunarLeap;
    if (!matches) return false;
    return e.repeatYearly || d == first;
  }
  if (e.repeatYearly) return d.month == first.month && d.day == first.day;
  return d == first;
}

class DayItems {
  const DayItems({
    required this.tasks,
    required this.reminders,
    required this.countdowns,
    required this.events,
    required this.holidays,
  });

  final List<TaskWithSubtasks> tasks;
  final List<Reminder> reminders;
  final List<Countdown> countdowns;
  final List<PersonalCalendarEvent> events;
  final List<Holiday> holidays;

  bool get isEmpty =>
      tasks.isEmpty &&
      reminders.isEmpty &&
      countdowns.isEmpty &&
      events.isEmpty &&
      holidays.isEmpty;
}

DayItems itemsOnDay(
  DateTime day, {
  required List<TaskWithSubtasks> tasks,
  required List<Reminder> reminders,
  required List<Countdown> countdowns,
  required List<PersonalCalendarEvent> events,
  bool officialHolidays = true,
  bool traditionalHolidays = true,
}) {
  final d = dateOnly(day);
  return DayItems(
    tasks: tasks
        .where((t) => !t.task.isArchived && taskOnDay(t.task, d))
        .toList(),
    reminders: reminders
        .where((r) => !r.isCompleted && sameDay(r.remindAt, d))
        .toList(),
    countdowns: countdowns.where((c) {
      if (c.isArchived) return false;
      final start = dateOnly(c.targetAt);
      final end = c.endAt == null ? start : dateOnly(c.endAt!);
      return !d.isBefore(start) && !d.isAfter(end);
    }).toList(),
    events: events.where((e) => personalEventOnDay(e, d)).toList(),
    holidays: holidaysOn(
      d,
      official: officialHolidays,
      traditional: traditionalHolidays,
    ),
  );
}
