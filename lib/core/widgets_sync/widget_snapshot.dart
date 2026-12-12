import '../../domain/entities/entities.dart';
import 'widget_art.dart';
import '../../domain/holidays.dart';
import '../../domain/lunar/lunar_calendar.dart';
import '../../domain/queries.dart';
import '../../domain/recurrence.dart';

/// Number of calendar days (from the 1st of the current month) the snapshot
/// carries, so the month widget still renders correctly after a month rolls
/// over while the app has not been opened.
const int snapshotDays = 100;

const int _maxCountdowns = 20;
const int _maxOpenTasks = 15;
const int _maxDoneTasks = 8;
const int _maxReminders = 15;

/// Builds the JSON-ready snapshot the native widgets render from. Native code
/// only filters/formats it against the current time; every lunar or
/// recurrence computation happens here so the widgets never need Flutter to
/// be running.
/// The countdowns widgets show: not archived, not past, pinned first then soonest.
List<Countdown> widgetCountdowns(List<Countdown> all, DateTime today) =>
    all.where((c) => !c.isArchived && !c.targetAt.isBefore(today)).toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return a.targetAt.compareTo(b.targetAt);
      });

Map<String, Object?> buildWidgetSnapshot({
  required DateTime now,
  required List<Countdown> countdowns,
  required List<TaskWithSubtasks> tasks,
  required List<Reminder> reminders,
  required List<PersonalCalendarEvent> events,
  bool officialHolidays = true,
  bool traditionalHolidays = true,
  WidgetArtSettings? art,
}) {
  final today = dateOnly(now);

  final cds = widgetCountdowns(countdowns, today);

  final open =
      tasks
          .map((t) => t.task)
          .where((t) => !t.isCompleted && !t.isArchived)
          .toList()
        ..sort((a, b) {
          final ad = a.dueAt, bd = b.dueAt;
          if (ad == null && bd == null)
            return a.sortOrder.compareTo(b.sortOrder);
          if (ad == null) return 1;
          if (bd == null) return -1;
          return ad.compareTo(bd);
        });
  final doneToday = tasks
      .map((t) => t.task)
      .where(
        (t) =>
            t.isCompleted &&
            !t.isArchived &&
            ((t.dueAt != null && dateOnly(t.dueAt!) == today) ||
                (t.completedAt != null && dateOnly(t.completedAt!) == today)),
      )
      .toList();

  final upcoming = <({Reminder r, DateTime at})>[];
  for (final r in reminders) {
    if (r.isCompleted) continue;
    var at = r.remindAt;
    var guard = 0;
    while (at.isBefore(now) && r.repeat != RepeatRule.none && guard++ < 400) {
      final next = nextOccurrence(
        from: at,
        rule: r.repeat,
        lunarDay: r.lunarDay,
        lunarMonth: r.lunarMonth,
        leapPolicy: r.leapPolicy,
        missingDayPolicy: r.missingDayPolicy,
      );
      if (next == null) break;
      at = next;
    }
    if (!at.isBefore(now)) upcoming.add((r: r, at: at));
  }
  upcoming.sort((a, b) => a.at.compareTo(b.at));

  final first = DateTime(now.year, now.month);
  final days = <Map<String, Object?>>[];
  for (var i = 0; i < snapshotDays; i++) {
    final d = DateTime(first.year, first.month, 1 + i);
    final l = LunarCalendar.solarToLunar(d);
    final hol = holidaysOn(
      d,
      official: officialHolidays,
      traditional: traditionalHolidays,
    );
    final evt = events.where((e) => personalEventOnDay(e, d)).toList();
    days.add({
      'y': d.year,
      'm': d.month,
      'd': d.day,
      'ld': l.day,
      'lm': l.month,
      'ly': l.year,
      'leap': l.isLeapMonth,
      'cc': LunarCalendar.dayCanChi(d),
      'mcc': LunarCalendar.monthCanChi(l),
      'ycc': LunarCalendar.yearCanChi(l.year),
      'hol': hol.isEmpty ? null : hol.first.name,
      'evt': evt.isEmpty ? null : evt.first.title,
    });
  }

  return {
    'v': 1,
    'generatedMs': now.millisecondsSinceEpoch,
    'countdowns': [
      for (final (i, c) in cds.take(_maxCountdowns).indexed)
        {
          'id': c.id,
          'title': c.title,
          'targetMs': c.targetAt.millisecondsSinceEpoch,
          'pinned': c.isPinned,
          if (art != null &&
              i < widgetArtMax &&
              widgetArtId(c, art) != null) ...{
            'art': widgetArtId(c, art),
            'frames': art.frames,
          },
        },
    ],
    'pending': open.length,
    'tasks': [
      for (final t in open.take(_maxOpenTasks)) _task(t, done: false),
      for (final t in doneToday.take(_maxDoneTasks)) _task(t, done: true),
    ],
    'reminders': [
      for (final u in upcoming.take(_maxReminders))
        {
          'id': u.r.id,
          'title': u.r.title,
          'atMs': u.at.millisecondsSinceEpoch,
          'loc': u.r.location,
        },
    ],
    'days': days,
  };
}

Map<String, Object?> _task(Task t, {required bool done}) => {
  'id': t.id,
  'title': t.title,
  'dueMs': t.dueAt?.millisecondsSinceEpoch,
  'hasTime': t.hasDueTime,
  'done': done,
};
