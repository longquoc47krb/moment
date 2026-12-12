import 'package:drift/drift.dart';

import '../../domain/entities/entities.dart';
import '../../domain/recurrence.dart';
import '../../domain/repositories/repositories.dart';
import '../db/app_database.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);
  final AppDatabase _db;

  @override
  Stream<List<Category>> watchAll() => (_db.select(
    _db.categories,
  )..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).watch();
}

class DriftCountdownRepository implements CountdownRepository {
  DriftCountdownRepository(this._db);
  final AppDatabase _db;

  CountdownsCompanion _companion(Countdown c) => CountdownsCompanion(
    title: Value(c.title),
    description: Value(c.description),
    targetAt: Value(c.targetAt),
    endAt: Value(c.endAt),
    isLunar: Value(c.isLunar),
    lunarDay: Value(c.lunarDay),
    lunarMonth: Value(c.lunarMonth),
    lunarYear: Value(c.lunarYear),
    lunarLeap: Value(c.lunarLeap),
    iconIndex: Value(c.iconIndex),
    gradientIndex: Value(c.gradientIndex),
    imagePath: Value(c.imagePath),
    categoryId: Value(c.categoryId),
    isPinned: Value(c.isPinned),
    isArchived: Value(c.isArchived),
    displayMode: Value(c.displayMode),
    remindBeforeMinutes: Value(c.remindBeforeMinutes),
    themeId: Value(c.themeId),
    themeJson: Value(c.themeJson),
    animationEnabled: Value(c.animationEnabled),
    animationIntensity: Value(c.animationIntensity),
    createdAt: Value(c.createdAt),
  );

  @override
  Stream<List<Countdown>> watchAll() =>
      (_db.select(_db.countdowns)..orderBy([
            (t) => OrderingTerm.desc(t.isPinned),
            (t) => OrderingTerm.asc(t.targetAt),
          ]))
          .watch();

  @override
  Stream<Countdown?> watchById(int id) => (_db.select(
    _db.countdowns,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  @override
  Future<int> save(Countdown c) async {
    if (c.isNew) return _db.into(_db.countdowns).insert(_companion(c));
    await (_db.update(
      _db.countdowns,
    )..where((t) => t.id.equals(c.id))).write(_companion(c));
    return c.id;
  }

  @override
  Future<void> delete(int id) =>
      (_db.delete(_db.countdowns)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> setPinned(int id, bool pinned) =>
      (_db.update(_db.countdowns)..where((t) => t.id.equals(id))).write(
        CountdownsCompanion(isPinned: Value(pinned)),
      );

  @override
  Future<void> setArchived(int id, bool archived) =>
      (_db.update(_db.countdowns)..where((t) => t.id.equals(id))).write(
        CountdownsCompanion(isArchived: Value(archived)),
      );

  @override
  Future<int> duplicate(int id) async {
    final src = await (_db.select(
      _db.countdowns,
    )..where((t) => t.id.equals(id))).getSingle();
    return save(
      src.copyWith(
        id: 0,
        title: '${src.title} (bản sao)',
        isPinned: false,
        isArchived: false,
        createdAt: DateTime.now(),
      ),
    );
  }
}

class DriftTaskRepository implements TaskRepository {
  DriftTaskRepository(this._db);
  final AppDatabase _db;

  TasksCompanion _companion(Task t) => TasksCompanion(
    title: Value(t.title),
    description: Value(t.description),
    notes: Value(t.notes),
    startDate: Value(t.startDate),
    dueAt: Value(t.dueAt),
    hasDueTime: Value(t.hasDueTime),
    priority: Value(t.priority),
    categoryId: Value(t.categoryId),
    isCompleted: Value(t.isCompleted),
    completedAt: Value(t.completedAt),
    sortOrder: Value(t.sortOrder),
    repeat: Value(t.repeat),
    remindBeforeMinutes: Value(t.remindBeforeMinutes),
    isArchived: Value(t.isArchived),
    createdAt: Value(t.createdAt),
  );

  JoinedSelectStatement<HasResultSet, dynamic> _joined() {
    final q = _db.select(_db.tasks).join([
      leftOuterJoin(_db.subtasks, _db.subtasks.taskId.equalsExp(_db.tasks.id)),
    ]);
    q.orderBy([
      OrderingTerm.asc(_db.tasks.sortOrder),
      OrderingTerm.desc(_db.tasks.id),
      OrderingTerm.asc(_db.subtasks.sortOrder),
    ]);
    return q;
  }

  List<TaskWithSubtasks> _group(List<TypedResult> rows) {
    final order = <int>[];
    final tasks = <int, Task>{};
    final subs = <int, List<Subtask>>{};
    for (final r in rows) {
      final t = r.readTable(_db.tasks);
      if (!tasks.containsKey(t.id)) {
        tasks[t.id] = t;
        subs[t.id] = [];
        order.add(t.id);
      }
      final s = r.readTableOrNull(_db.subtasks);
      if (s != null) subs[t.id]!.add(s);
    }
    return [for (final id in order) TaskWithSubtasks(tasks[id]!, subs[id]!)];
  }

  @override
  Stream<List<TaskWithSubtasks>> watchAll() => _joined().watch().map(_group);

  @override
  Stream<TaskWithSubtasks?> watchById(int id) {
    final q = _joined()..where(_db.tasks.id.equals(id));
    return q.watch().map((rows) {
      final g = _group(rows);
      return g.isEmpty ? null : g.first;
    });
  }

  @override
  Future<int> save(Task task, List<Subtask> subtasks) {
    return _db.transaction(() async {
      int id;
      if (task.isNew) {
        // New tasks go to the top of the manual order.
        final minOrder =
            await (_db.selectOnly(_db.tasks)
                  ..addColumns([_db.tasks.sortOrder.min()]))
                .map((r) => r.read(_db.tasks.sortOrder.min()))
                .getSingleOrNull();
        id = await _db
            .into(_db.tasks)
            .insert(_companion(task.copyWith(sortOrder: (minOrder ?? 0) - 1)));
      } else {
        id = task.id;
        await (_db.update(
          _db.tasks,
        )..where((t) => t.id.equals(id))).write(_companion(task));
      }
      await (_db.delete(_db.subtasks)..where((s) => s.taskId.equals(id))).go();
      for (var i = 0; i < subtasks.length; i++) {
        final s = subtasks[i];
        await _db
            .into(_db.subtasks)
            .insert(
              SubtasksCompanion.insert(
                taskId: id,
                title: s.title,
                isDone: Value(s.isDone),
                sortOrder: Value(i),
              ),
            );
      }
      return id;
    });
  }

  @override
  Future<void> delete(int id) =>
      (_db.delete(_db.tasks)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> setCompleted(int id, bool completed) {
    return _db.transaction(() async {
      final task = await (_db.select(
        _db.tasks,
      )..where((t) => t.id.equals(id))).getSingle();
      if (task.isCompleted == completed) return;
      await (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          isCompleted: Value(completed),
          completedAt: Value(completed ? DateTime.now() : null),
        ),
      );
      if (completed && task.repeat != RepeatRule.none) {
        final base = task.dueAt ?? task.startDate;
        final next = base == null
            ? null
            : nextOccurrence(from: base, rule: task.repeat);
        if (next != null) {
          final shift = next.difference(base!);
          await _db
              .into(_db.tasks)
              .insert(
                _companion(
                  task.copyWith(
                    id: 0,
                    isCompleted: false,
                    completedAt: () => null,
                    dueAt: task.dueAt == null ? null : () => next,
                    startDate: task.startDate == null
                        ? null
                        : () => task.startDate!.add(shift),
                    createdAt: DateTime.now(),
                  ),
                ),
              );
        }
      }
    });
  }

  @override
  Future<void> setSubtaskDone(int subtaskId, bool done) =>
      (_db.update(_db.subtasks)..where((s) => s.id.equals(subtaskId))).write(
        SubtasksCompanion(isDone: Value(done)),
      );

  @override
  Future<void> setArchived(int id, bool archived) =>
      (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(isArchived: Value(archived)),
      );

  @override
  Future<void> reorder(List<int> orderedIds) {
    return _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.tasks)..where((t) => t.id.equals(orderedIds[i])))
            .write(TasksCompanion(sortOrder: Value(i)));
      }
    });
  }
}

class DriftReminderRepository implements ReminderRepository {
  DriftReminderRepository(this._db);
  final AppDatabase _db;

  RemindersCompanion _companion(Reminder r) => RemindersCompanion(
    title: Value(r.title),
    description: Value(r.description),
    location: Value(r.location),
    remindAt: Value(r.remindAt),
    repeat: Value(r.repeat),
    advanceMinutes: Value(r.advanceMinutes),
    isCompleted: Value(r.isCompleted),
    completedAt: Value(r.completedAt),
    lunarDay: Value(r.lunarDay),
    lunarMonth: Value(r.lunarMonth),
    leapPolicy: Value(r.leapPolicy),
    missingDayPolicy: Value(r.missingDayPolicy),
    createdAt: Value(r.createdAt),
  );

  @override
  Stream<List<Reminder>> watchAll() => (_db.select(
    _db.reminders,
  )..orderBy([(t) => OrderingTerm.asc(t.remindAt)])).watch();

  @override
  Stream<Reminder?> watchById(int id) => (_db.select(
    _db.reminders,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  @override
  Future<int> save(Reminder r) async {
    if (r.isNew) return _db.into(_db.reminders).insert(_companion(r));
    await (_db.update(
      _db.reminders,
    )..where((t) => t.id.equals(r.id))).write(_companion(r));
    return r.id;
  }

  @override
  Future<void> delete(int id) =>
      (_db.delete(_db.reminders)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> setCompleted(int id, bool completed) async {
    final r = await (_db.select(
      _db.reminders,
    )..where((t) => t.id.equals(id))).getSingle();
    if (completed && r.repeat != RepeatRule.none) {
      final next = nextOccurrence(
        from: r.remindAt,
        rule: r.repeat,
        lunarDay: r.lunarDay,
        lunarMonth: r.lunarMonth,
        leapPolicy: r.leapPolicy,
        missingDayPolicy: r.missingDayPolicy,
      );
      if (next != null) {
        await (_db.update(_db.reminders)..where((t) => t.id.equals(id))).write(
          RemindersCompanion(remindAt: Value(next)),
        );
        return;
      }
    }
    await (_db.update(_db.reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(
        isCompleted: Value(completed),
        completedAt: Value(completed ? DateTime.now() : null),
      ),
    );
  }
}

class DriftCalendarEventRepository implements CalendarEventRepository {
  DriftCalendarEventRepository(this._db);
  final AppDatabase _db;

  PersonalCalendarEventsCompanion _companion(PersonalCalendarEvent e) =>
      PersonalCalendarEventsCompanion(
        title: Value(e.title),
        note: Value(e.note),
        date: Value(e.date),
        isLunar: Value(e.isLunar),
        lunarDay: Value(e.lunarDay),
        lunarMonth: Value(e.lunarMonth),
        lunarLeap: Value(e.lunarLeap),
        repeatYearly: Value(e.repeatYearly),
        kind: Value(e.kind),
      );

  @override
  Stream<List<PersonalCalendarEvent>> watchAll() =>
      _db.select(_db.personalCalendarEvents).watch();

  @override
  Future<int> save(PersonalCalendarEvent e) async {
    if (e.id == 0) {
      return _db.into(_db.personalCalendarEvents).insert(_companion(e));
    }
    await (_db.update(
      _db.personalCalendarEvents,
    )..where((t) => t.id.equals(e.id))).write(_companion(e));
    return e.id;
  }

  @override
  Future<void> delete(int id) => (_db.delete(
    _db.personalCalendarEvents,
  )..where((t) => t.id.equals(id))).go();
}
