import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/notifications/notification_service.dart';
import 'package:moment/domain/entities/entities.dart';
import 'package:moment/domain/notifications/notification_planner.dart';

final now = DateTime(2026, 12, 11, 9);

Reminder reminder({
  int id = 1,
  DateTime? at,
  RepeatRule repeat = RepeatRule.none,
  List<int> advance = const [],
  bool done = false,
  int? lunarDay,
  int? lunarMonth,
  String? location,
}) => Reminder(
  id: id,
  title: 'R$id',
  description: '',
  location: location,
  remindAt: at ?? DateTime(2026, 12, 12, 14),
  repeat: repeat,
  advanceMinutes: advance,
  isCompleted: done,
  lunarDay: lunarDay,
  lunarMonth: lunarMonth,
  leapPolicy: LeapMonthPolicy.regularOnly,
  missingDayPolicy: MissingDayPolicy.lastDayOfMonth,
  createdAt: now,
);

Task task({
  int id = 1,
  DateTime? due,
  bool hasTime = true,
  int? before,
  bool done = false,
  bool archived = false,
}) => Task(
  id: id,
  title: 'T$id',
  description: '',
  notes: '',
  dueAt: due,
  hasDueTime: hasTime,
  priority: TaskPriority.medium,
  isCompleted: done,
  sortOrder: 0,
  repeat: RepeatRule.none,
  remindBeforeMinutes: before,
  isArchived: archived,
  createdAt: now,
);

Countdown countdown({
  int id = 1,
  required DateTime at,
  int? before,
  bool archived = false,
}) => Countdown(
  id: id,
  title: 'C$id',
  description: '',
  targetAt: at,
  isLunar: false,
  lunarLeap: false,
  iconIndex: 0,
  gradientIndex: 0,
  isPinned: false,
  isArchived: archived,
  displayMode: CountdownDisplayMode.largeNumber,
  remindBeforeMinutes: before,
  createdAt: now,
);

List<PlannedNotification> plan({
  List<Reminder> r = const [],
  List<Task> t = const [],
  List<Countdown> c = const [],
}) => planNotifications(
  now: now,
  reminders: r,
  tasks: [for (final x in t) TaskWithSubtasks(x, const [])],
  countdowns: c,
);

void main() {
  group('reminders', () {
    test('one-off with advance offsets yields one per offset, sorted', () {
      final p = plan(
        r: [
          reminder(advance: [10, 60]),
        ],
      );
      expect(p.map((n) => n.when).toList(), [
        DateTime(2026, 12, 12, 13),
        DateTime(2026, 12, 12, 13, 50),
        DateTime(2026, 12, 12, 14),
      ]);
      expect(p.first.body, startsWith('Còn 1 giờ'));
      expect(p.every((n) => n.canComplete), isTrue);
    });

    test('completed and past reminders are skipped', () {
      expect(plan(r: [reminder(done: true)]), isEmpty);
      expect(plan(r: [reminder(at: DateTime(2026, 12, 1))]), isEmpty);
    });

    test('an advance offset already in the past is dropped, not the rest', () {
      final p = plan(
        r: [
          reminder(at: DateTime(2026, 12, 11, 9, 30), advance: [60, 10]),
        ],
      );
      expect(p.map((n) => n.when).toList(), [
        DateTime(2026, 12, 11, 9, 20),
        DateTime(2026, 12, 11, 9, 30),
      ]);
    });

    test('daily repeat is pre-scheduled $occurrencesAhead occurrences', () {
      final p = plan(r: [reminder(repeat: RepeatRule.daily)]);
      expect(p.length, occurrencesAhead);
      expect(p.last.when, DateTime(2026, 12, 17, 14));
    });

    test('lunar yearly repeat follows the lunar calendar', () {
      // 15/1 âm lịch: 2027-02-21 solar; the planner must land on lunar dates.
      final p = plan(
        r: [
          reminder(
            at: DateTime(2026, 12, 12, 8),
            repeat: RepeatRule.lunarYearly,
            lunarDay: 15,
            lunarMonth: 1,
          ),
        ],
      );
      expect(p.length, occurrencesAhead);
      expect(p[1].when.isAfter(DateTime(2026, 12, 12, 8)), isTrue);
      expect(p[1].when.hour, 8);
    });

    test('location appears in the body', () {
      final p = plan(r: [reminder(location: 'Phòng A')]);
      expect(p.single.body, 'Phòng A');
    });
  });

  group('tasks', () {
    test('timed task fires at due time and before', () {
      final p = plan(t: [task(due: DateTime(2026, 12, 12, 17), before: 30)]);
      expect(p.map((n) => n.when).toList(), [
        DateTime(2026, 12, 12, 16, 30),
        DateTime(2026, 12, 12, 17),
      ]);
    });

    test('date-only task fires at $dateOnlyTaskHour:00', () {
      final p = plan(t: [task(due: DateTime(2026, 12, 15), hasTime: false)]);
      expect(p.single.when, DateTime(2026, 12, 15, dateOnlyTaskHour));
    });

    test('completed, archived and undated tasks are skipped', () {
      expect(
        plan(
          t: [
            task(id: 1, due: DateTime(2026, 12, 12), done: true),
            task(id: 2, due: DateTime(2026, 12, 12), archived: true),
            task(id: 3),
          ],
        ),
        isEmpty,
      );
    });
  });

  group('countdowns', () {
    test('fires at target and before; archived and past are skipped', () {
      final p = plan(
        c: [
          countdown(id: 1, at: DateTime(2027, 2, 6), before: 1440),
          countdown(id: 2, at: DateTime(2027, 2, 6), archived: true),
          countdown(id: 3, at: DateTime(2026, 1, 1)),
        ],
      );
      expect(p.map((n) => n.when).toList(), [
        DateTime(2027, 2, 5),
        DateTime(2027, 2, 6),
      ]);
      expect(p.first.body, 'Còn 1 ngày');
      expect(p.any((n) => n.canComplete), isFalse);
    });
  });

  group('engine', () {
    test('ids are stable and unique across the plan', () {
      final input = (
        r: [
          reminder(id: 1, advance: [5, 15], repeat: RepeatRule.weekly),
        ],
        t: [task(id: 1, due: DateTime(2026, 12, 20, 10), before: 60)],
        c: [countdown(id: 1, at: DateTime(2027, 1, 1), before: 60)],
      );
      final a = plan(r: input.r, t: input.t, c: input.c);
      final b = plan(r: input.r, t: input.t, c: input.c);
      expect(a.map((n) => n.id).toList(), b.map((n) => n.id).toList());
      expect(a.map((n) => n.id).toSet().length, a.length);
      expect(a.every((n) => n.id >= 0 && n.id <= 0x7fffffff), isTrue);
    });

    test('same entity id in different kinds never collides', () {
      final p = plan(
        r: [reminder(id: 7)],
        t: [task(id: 7, due: DateTime(2026, 12, 12, 14))],
        c: [countdown(id: 7, at: DateTime(2026, 12, 12, 14))],
      );
      expect(p.map((n) => n.id).toSet().length, 3);
    });

    test('capped at $maxPendingNotifications, keeping the earliest', () {
      final many = [
        for (var i = 1; i <= 300; i++)
          reminder(
            id: i,
            at: DateTime(2026, 12, 12).add(Duration(minutes: i)),
            advance: [5],
          ),
      ];
      final p = plan(r: many);
      expect(p.length, maxPendingNotifications);
      expect(
        p.first.when,
        DateTime(2026, 12, 12, 0, 1).subtract(const Duration(minutes: 5)),
      );
      for (var i = 1; i < p.length; i++) {
        expect(p[i].when.isBefore(p[i - 1].when), isFalse);
      }
    });

    test('payload round-trips to the right route', () {
      final p = plan(
        r: [reminder(id: 4)],
        t: [task(id: 5, due: DateTime(2026, 12, 12, 14))],
        c: [countdown(id: 6, at: DateTime(2026, 12, 12, 14))],
      );
      final routes = {for (final n in p) n.kind: routeFromPayload(n.payload)};
      expect(routes[NotificationKind.reminder], '/reminders/4/edit');
      expect(routes[NotificationKind.task], '/tasks/5');
      expect(routes[NotificationKind.countdown], '/countdown/6');
      final body = jsonDecode(p.first.payload) as Map<String, dynamic>;
      expect(body['t'], isNotEmpty);
    });

    test('routeFromPayload rejects junk', () {
      expect(routeFromPayload(null), isNull);
      expect(routeFromPayload(''), isNull);
      expect(routeFromPayload('not json'), isNull);
      expect(routeFromPayload('{"k":"x","i":1}'), isNull);
    });
  });
}
