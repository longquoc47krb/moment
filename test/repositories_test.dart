import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment/data/db/app_database.dart';
import 'package:moment/data/repositories/drift_repositories.dart';
import 'package:moment/domain/entities/entities.dart';

Task newTask(
  String title, {
  DateTime? due,
  RepeatRule repeat = RepeatRule.none,
}) => Task(
  id: 0,
  title: title,
  description: '',
  notes: '',
  dueAt: due,
  hasDueTime: false,
  priority: TaskPriority.medium,
  isCompleted: false,
  sortOrder: 0,
  repeat: repeat,
  isArchived: false,
  createdAt: DateTime(2026, 1, 1),
);

Countdown newCountdown(String title, DateTime at) => Countdown(
  id: 0,
  title: title,
  description: '',
  targetAt: at,
  isLunar: false,
  lunarLeap: false,
  iconIndex: 0,
  gradientIndex: 0,
  isPinned: false,
  isArchived: false,
  displayMode: CountdownDisplayMode.largeNumber,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('default categories are seeded once', () async {
    final cats = await DriftCategoryRepository(db).watchAll().first;
    expect(cats.map((c) => c.name), contains('Công việc'));
    expect(cats.length, AppDatabase.defaultCategories.length);
  });

  group('countdowns', () {
    late DriftCountdownRepository repo;
    setUp(() => repo = DriftCountdownRepository(db));

    test('create, read, update, pin, archive, duplicate, delete', () async {
      final id = await repo.save(newCountdown('Tết', DateTime(2027, 2, 6, 0)));
      var list = await repo.watchAll().first;
      expect(list.single.title, 'Tết');
      expect(list.single.targetAt, DateTime(2027, 2, 6, 0));

      await repo.save(list.single.copyWith(title: 'Tết Đinh Mùi'));
      expect((await repo.watchById(id).first)!.title, 'Tết Đinh Mùi');

      await repo.setPinned(id, true);
      expect((await repo.watchById(id).first)!.isPinned, isTrue);

      await repo.setArchived(id, true);
      expect((await repo.watchById(id).first)!.isArchived, isTrue);

      final copyId = await repo.duplicate(id);
      final copy = (await repo.watchById(copyId).first)!;
      expect(copy.title, 'Tết Đinh Mùi (bản sao)');
      expect(copy.isPinned, isFalse);
      expect(copy.isArchived, isFalse);

      await repo.delete(id);
      expect(await repo.watchById(id).first, isNull);
      list = await repo.watchAll().first;
      expect(list.length, 1);
    });

    test('background theme and animation settings round-trip', () async {
      final id = await repo.save(
        newCountdown('Chuyến đi', DateTime(2027, 3, 1)).copyWith(
          themeId: () => 'travel',
          themeJson: () => '{"x":1}',
          animationEnabled: () => false,
          animationIntensity: () => 'high',
        ),
      );
      var c = (await repo.watchById(id).first)!;
      expect(c.themeId, 'travel');
      expect(c.themeJson, '{"x":1}');
      expect(c.animationEnabled, isFalse);
      expect(c.animationIntensity, 'high');

      // Changing the background leaves the rest of the event untouched.
      await repo.save(
        c.copyWith(
          themeId: () => null,
          animationEnabled: () => null,
          animationIntensity: () => null,
        ),
      );
      c = (await repo.watchById(id).first)!;
      expect(c.themeId, isNull);
      expect(c.animationEnabled, isNull);
      expect(c.animationIntensity, isNull);
      expect(c.title, 'Chuyến đi');
      expect(c.targetAt, DateTime(2027, 3, 1));

      // A duplicate keeps the background of the original.
      await repo.save(c.copyWith(themeId: () => 'wedding'));
      final copyId = await repo.duplicate(id);
      expect((await repo.watchById(copyId).first)!.themeId, 'wedding');
    });

    test('pinned events sort first, then by date', () async {
      await repo.save(newCountdown('B', DateTime(2027, 5, 1)));
      await repo.save(newCountdown('A', DateTime(2027, 3, 1)));
      final cId = await repo.save(newCountdown('C', DateTime(2027, 9, 1)));
      await repo.setPinned(cId, true);
      final titles = (await repo.watchAll().first).map((c) => c.title);
      expect(titles, ['C', 'A', 'B']);
    });
  });

  group('tasks', () {
    late DriftTaskRepository repo;
    setUp(() => repo = DriftTaskRepository(db));

    Subtask sub(String t, {bool done = false}) =>
        Subtask(id: 0, taskId: 0, title: t, isDone: done, sortOrder: 0);

    test('save with subtasks, toggle subtask, replace checklist', () async {
      final id = await repo.save(newTask('Báo cáo'), [
        sub('Số liệu'),
        sub('Slide'),
      ]);
      var t = (await repo.watchById(id).first)!;
      expect(t.subtasks.map((s) => s.title), ['Số liệu', 'Slide']);

      await repo.setSubtaskDone(t.subtasks.first.id, true);
      t = (await repo.watchById(id).first)!;
      expect(t.doneCount, 1);

      await repo.save(t.task.copyWith(title: 'Báo cáo Q4'), [sub('Chỉ một')]);
      t = (await repo.watchById(id).first)!;
      expect(t.task.title, 'Báo cáo Q4');
      expect(t.subtasks.single.title, 'Chỉ một');
    });

    test('deleting a task cascades to subtasks', () async {
      final id = await repo.save(newTask('X'), [sub('a'), sub('b')]);
      await repo.delete(id);
      expect(await db.select(db.subtasks).get(), isEmpty);
    });

    test('complete / uncomplete', () async {
      final id = await repo.save(newTask('X'), []);
      await repo.setCompleted(id, true);
      var t = (await repo.watchById(id).first)!.task;
      expect(t.isCompleted, isTrue);
      expect(t.completedAt, isNotNull);
      await repo.setCompleted(id, false);
      t = (await repo.watchById(id).first)!.task;
      expect(t.isCompleted, isFalse);
      expect(t.completedAt, isNull);
    });

    test('completing a repeating task creates the next occurrence', () async {
      final id = await repo.save(
        newTask(
          'Tập thể dục',
          due: DateTime(2026, 3, 10),
          repeat: RepeatRule.weekly,
        ),
        [],
      );
      await repo.setCompleted(id, true);
      final all = await repo.watchAll().first;
      expect(all.length, 2);
      final next = all.firstWhere((t) => !t.task.isCompleted).task;
      expect(next.dueAt, DateTime(2026, 3, 17));
      expect(next.repeat, RepeatRule.weekly);
    });

    test('reorder persists manual order; new tasks go on top', () async {
      final a = await repo.save(newTask('A'), []);
      final b = await repo.save(newTask('B'), []);
      final c = await repo.save(newTask('C'), []);
      expect((await repo.watchAll().first).map((t) => t.task.title), [
        'C',
        'B',
        'A',
      ]);
      await repo.reorder([a, c, b]);
      expect((await repo.watchAll().first).map((t) => t.task.title), [
        'A',
        'C',
        'B',
      ]);
    });
  });

  group('reminders', () {
    late DriftReminderRepository repo;
    setUp(() => repo = DriftReminderRepository(db));

    Reminder rem(
      DateTime at,
      RepeatRule r, {
      int? lunarDay,
      int? lunarMonth,
      List<int> adv = const [],
    }) => Reminder(
      id: 0,
      title: 'Họp',
      description: '',
      remindAt: at,
      repeat: r,
      advanceMinutes: adv,
      isCompleted: false,
      lunarDay: lunarDay,
      lunarMonth: lunarMonth,
      leapPolicy: LeapMonthPolicy.regularOnly,
      missingDayPolicy: MissingDayPolicy.lastDayOfMonth,
      createdAt: DateTime(2026, 1, 1),
    );

    test('advance minutes round-trip', () async {
      final id = await repo.save(
        rem(DateTime(2026, 5, 1, 9), RepeatRule.none, adv: [10, 60, 1440]),
      );
      expect((await repo.watchById(id).first)!.advanceMinutes, [10, 60, 1440]);
    });

    test('one-off completes; repeating advances', () async {
      final one = await repo.save(
        rem(DateTime(2026, 5, 1, 9), RepeatRule.none),
      );
      await repo.setCompleted(one, true);
      expect((await repo.watchById(one).first)!.isCompleted, isTrue);

      final rep = await repo.save(
        rem(DateTime(2026, 5, 1, 9), RepeatRule.daily),
      );
      await repo.setCompleted(rep, true);
      final r = (await repo.watchById(rep).first)!;
      expect(r.isCompleted, isFalse);
      expect(r.remindAt, DateTime(2026, 5, 2, 9));
    });

    test('lunar yearly reminder advances to next lunar date', () async {
      final id = await repo.save(
        rem(
          DateTime(2024, 9, 17, 8),
          RepeatRule.lunarYearly,
          lunarDay: 15,
          lunarMonth: 8,
        ),
      );
      await repo.setCompleted(id, true);
      expect(
        (await repo.watchById(id).first)!.remindAt,
        DateTime(2025, 10, 6, 8),
      );
    });
  });

  test('personal calendar events CRUD', () async {
    final repo = DriftCalendarEventRepository(db);
    final id = await repo.save(
      PersonalCalendarEvent(
        id: 0,
        title: 'Giỗ ông',
        note: '',
        date: DateTime(2026, 4, 2),
        isLunar: true,
        lunarDay: 15,
        lunarMonth: 2,
        lunarLeap: false,
        repeatYearly: true,
        kind: CalendarEventKind.anniversary,
      ),
    );
    var all = await repo.watchAll().first;
    expect(all.single.lunarDay, 15);
    await repo.delete(id);
    all = await repo.watchAll().first;
    expect(all, isEmpty);
  });
}
