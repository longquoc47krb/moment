import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/entities/entities.dart';

part 'app_database.g.dart';

class IntListConverter extends TypeConverter<List<int>, String> {
  const IntListConverter();

  @override
  List<int> fromSql(String fromDb) => (jsonDecode(fromDb) as List).cast<int>();

  @override
  String toSql(List<int> value) => jsonEncode(value);
}

@UseRowClass(Category)
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get colorValue => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@UseRowClass(Countdown)
class Countdowns extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get targetAt => dateTime()();
  DateTimeColumn get endAt => dateTime().nullable()();
  BoolColumn get isLunar => boolean().withDefault(const Constant(false))();
  IntColumn get lunarDay => integer().nullable()();
  IntColumn get lunarMonth => integer().nullable()();
  IntColumn get lunarYear => integer().nullable()();
  BoolColumn get lunarLeap => boolean().withDefault(const Constant(false))();
  IntColumn get iconIndex => integer()();
  IntColumn get gradientIndex => integer().withDefault(const Constant(0))();
  TextColumn get imagePath => text().nullable()();
  IntColumn get categoryId => integer().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.setNull,
  )();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get displayMode => intEnum<CountdownDisplayMode>()();
  IntColumn get remindBeforeMinutes => integer().nullable()();
  TextColumn get themeId => text().nullable()();
  TextColumn get themeJson => text().nullable()();
  BoolColumn get animationEnabled => boolean().nullable()();
  TextColumn get animationIntensity => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@UseRowClass(Task)
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  BoolColumn get hasDueTime => boolean().withDefault(const Constant(false))();
  IntColumn get priority => intEnum<TaskPriority>()();
  IntColumn get categoryId => integer().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.setNull,
  )();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get repeat => intEnum<RepeatRule>()();
  IntColumn get remindBeforeMinutes => integer().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

@UseRowClass(Subtask)
class Subtasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get taskId =>
      integer().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@UseRowClass(Reminder)
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get location => text().nullable()();
  DateTimeColumn get remindAt => dateTime()();
  IntColumn get repeat => intEnum<RepeatRule>()();
  TextColumn get advanceMinutes => text().map(const IntListConverter())();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get lunarDay => integer().nullable()();
  IntColumn get lunarMonth => integer().nullable()();
  IntColumn get leapPolicy => intEnum<LeapMonthPolicy>()();
  IntColumn get missingDayPolicy => intEnum<MissingDayPolicy>()();
  DateTimeColumn get createdAt => dateTime()();
}

@UseRowClass(PersonalCalendarEvent)
class PersonalCalendarEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get date => dateTime()();
  BoolColumn get isLunar => boolean().withDefault(const Constant(false))();
  IntColumn get lunarDay => integer().nullable()();
  IntColumn get lunarMonth => integer().nullable()();
  BoolColumn get lunarLeap => boolean().withDefault(const Constant(false))();
  BoolColumn get repeatYearly => boolean().withDefault(const Constant(true))();
  IntColumn get kind => intEnum<CalendarEventKind>()();
}

@DriftDatabase(
  tables: [
    Categories,
    Countdowns,
    Tasks,
    Subtasks,
    Reminders,
    PersonalCalendarEvents,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'moment'));

  @override
  int get schemaVersion => 3;

  /// Default categories (user data, editable later), seeded on first run.
  static const defaultCategories = [
    ('Cá nhân', 0xFF5577EE),
    ('Công việc', 0xFF79CEB5),
    ('Học tập', 0xFFA99AF4),
    ('Sức khỏe', 0xFFF07883),
    ('Sinh nhật', 0xFFF3B75F),
    ('Du lịch', 0xFF6EC6E6),
  ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (var i = 0; i < defaultCategories.length; i++) {
        final c = defaultCategories[i];
        await into(categories).insert(
          CategoriesCompanion.insert(
            name: c.$1,
            colorValue: c.$2,
            sortOrder: Value(i),
          ),
        );
      }
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(countdowns, countdowns.themeId);
        await m.addColumn(countdowns, countdowns.themeJson);
      }
      if (from < 3) {
        await m.addColumn(countdowns, countdowns.animationEnabled);
        await m.addColumn(countdowns, countdowns.animationIntensity);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
