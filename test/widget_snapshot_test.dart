import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/widgets_sync/widget_snapshot.dart';
import 'package:moment/core/widgets_sync/widget_sync.dart';
import 'package:moment/data/providers.dart';
import 'package:moment/domain/entities/entities.dart';

import 'helpers.dart';
import 'notification_planner_test.dart' show countdown, reminder, task;

Map<String, Object?> snap({
  List<Countdown> c = const [],
  List<Task> t = const [],
  List<Reminder> r = const [],
  List<PersonalCalendarEvent> e = const [],
}) => buildWidgetSnapshot(
  now: DateTime(2026, 12, 11, 9),
  countdowns: c,
  tasks: [for (final x in t) TaskWithSubtasks(x, const [])],
  reminders: r,
  events: e,
);

List<Map<String, Object?>> list(Map<String, Object?> s, String k) =>
    (s[k]! as List).cast<Map<String, Object?>>();

void main() {
  test('days cover the month from the 1st with correct lunar data', () {
    final s = snap();
    final days = list(s, 'days');
    expect(days.length, snapshotDays);
    expect(days.first['d'], 1);
    expect(days.first['m'], 12);
    final today = days.firstWhere((d) => d['d'] == 11 && d['m'] == 12);
    expect(today['ld'], 3); // 11/12/2026 is 3/11 âm lịch
    expect(today['lm'], 11);
    expect(today['leap'], false);
    expect(today['ycc'], 'Bính Ngọ');
    expect(today['cc'], isNotEmpty);
    final newYear = days.firstWhere((d) => d['m'] == 1 && d['y'] == 2027);
    expect(newYear['hol'], isNotNull);
  });

  test('countdowns: pinned first, archived and past dropped', () {
    final s = snap(
      c: [
        countdown(id: 1, at: DateTime(2027, 2, 6)),
        countdown(id: 2, at: DateTime(2026, 12, 20)),
        countdown(id: 3, at: DateTime(2026, 1, 1)),
        countdown(id: 4, at: DateTime(2026, 12, 25), archived: true),
      ],
    );
    expect(list(s, 'countdowns').map((c) => c['id']), [2, 1]);
  });

  test('tasks: open sorted by due, undated last; done kept for progress', () {
    final s = snap(
      t: [
        task(id: 1),
        task(id: 2, due: DateTime(2026, 12, 12, 10)),
        task(id: 3, due: DateTime(2026, 12, 11, 8)),
        task(id: 4, due: DateTime(2026, 12, 11, 7), done: true),
        task(id: 5, due: DateTime(2026, 12, 1), done: true),
        task(id: 6, due: DateTime(2026, 12, 11), archived: true),
      ],
    );
    final tasks = list(s, 'tasks');
    expect(tasks.where((t) => t['done'] == false).map((t) => t['id']), [
      3,
      2,
      1,
    ]);
    expect(tasks.where((t) => t['done'] == true).map((t) => t['id']), [4]);
    expect(s['pending'], 3);
  });

  test('repeating reminder is rolled forward to its next occurrence', () {
    final s = snap(
      r: [
        reminder(
          id: 1,
          at: DateTime(2026, 12, 1, 8),
          repeat: RepeatRule.weekly,
        ),
        reminder(id: 2, at: DateTime(2026, 12, 1, 8)),
        reminder(id: 3, at: DateTime(2026, 12, 12, 8), done: true),
      ],
    );
    final r = list(s, 'reminders');
    expect(r.length, 1);
    expect(r.single['id'], 1);
    expect(
      DateTime.fromMillisecondsSinceEpoch(r.single['atMs']! as int),
      DateTime(2026, 12, 15, 8),
    );
  });

  test('routeFromWidgetUri maps every widget link', () {
    String? r(String u) => routeFromWidgetUri(Uri.parse(u));
    expect(r('moment://countdown/3'), '/countdown/3');
    expect(r('moment://task/4'), '/tasks/4');
    expect(r('moment://reminder/5'), '/reminders/5/edit');
    expect(r('moment://new/task'), '/tasks/new');
    expect(r('moment://new/reminder'), '/reminders/new');
    expect(r('moment://new/countdown'), '/countdown/new');
    expect(r('moment://calendar'), '/calendar');
    expect(r('moment://new/other'), isNull);
    expect(r('https://x/task/1'), isNull);
    expect(routeFromWidgetUri(null), isNull);
  });

  testWidgets('database changes are published to the widget sink', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await settle(tester);
    final sink = app.container.read(widgetSinkProvider) as FakeWidgetSink;
    await app.container
        .read(reminderRepositoryProvider)
        .save(reminder(id: 0, at: DateTime(2026, 12, 12, 14)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(sink.publishes, greaterThan(0));
    expect(list(sink.last!, 'reminders').length, 1);
  });
}
