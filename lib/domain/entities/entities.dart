/// Pure domain entities. Drift maps table rows directly onto these classes
/// (see data/db/app_database.dart), so the domain layer has no Drift import.

enum TaskPriority { low, medium, high, urgent }

enum CountdownDisplayMode { largeNumber, circular, flipClock }

enum RepeatRule {
  none,
  daily,
  weekly,
  monthly,
  yearly,
  lunarMonthly,
  lunarYearly,
}

enum LeapMonthPolicy { regularOnly, leapOnly, both }

enum MissingDayPolicy { lastDayOfMonth, skip }

enum CalendarEventKind { personal, anniversary }

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.sortOrder,
  });

  final int id;
  final String name;
  final int colorValue;
  final int sortOrder;
}

class Countdown {
  const Countdown({
    required this.id,
    required this.title,
    required this.description,
    required this.targetAt,
    this.endAt,
    required this.isLunar,
    this.lunarDay,
    this.lunarMonth,
    this.lunarYear,
    required this.lunarLeap,
    required this.iconIndex,
    required this.gradientIndex,
    this.imagePath,
    this.categoryId,
    required this.isPinned,
    required this.isArchived,
    required this.displayMode,
    this.remindBeforeMinutes,
    this.themeId,
    this.themeJson,
    this.animationEnabled,
    this.animationIntensity,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String description;
  final DateTime targetAt;

  /// Optional end for multi-day events.
  final DateTime? endAt;
  final bool isLunar;
  final int? lunarDay;
  final int? lunarMonth;
  final int? lunarYear;
  final bool lunarLeap;
  final int iconIndex;
  final int gradientIndex;
  final String? imagePath;
  final int? categoryId;
  final bool isPinned;
  final bool isArchived;
  final CountdownDisplayMode displayMode;
  final int? remindBeforeMinutes;

  /// Animated background theme. null = automatic (by title), `none` = off.
  final String? themeId;

  /// Settings of the `custom` theme (JSON), see `CustomThemeSpec`.
  final String? themeJson;

  /// Per-event animation switch; null follows the app-wide setting.
  final bool? animationEnabled;

  /// Per-event motion level (`low` / `medium` / `high`); null follows the app.
  final String? animationIntensity;
  final DateTime createdAt;

  bool get isNew => id == 0;

  /// Past events are shown as ended (and eligible for archiving).
  bool hasEnded(DateTime now) => (endAt ?? targetAt).isBefore(now);

  Countdown copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? targetAt,
    DateTime? Function()? endAt,
    bool? isLunar,
    int? lunarDay,
    int? lunarMonth,
    int? lunarYear,
    bool? lunarLeap,
    int? iconIndex,
    int? gradientIndex,
    String? Function()? imagePath,
    int? Function()? categoryId,
    bool? isPinned,
    bool? isArchived,
    CountdownDisplayMode? displayMode,
    int? Function()? remindBeforeMinutes,
    String? Function()? themeId,
    String? Function()? themeJson,
    bool? Function()? animationEnabled,
    String? Function()? animationIntensity,
    DateTime? createdAt,
  }) => Countdown(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    targetAt: targetAt ?? this.targetAt,
    endAt: endAt != null ? endAt() : this.endAt,
    isLunar: isLunar ?? this.isLunar,
    lunarDay: lunarDay ?? this.lunarDay,
    lunarMonth: lunarMonth ?? this.lunarMonth,
    lunarYear: lunarYear ?? this.lunarYear,
    lunarLeap: lunarLeap ?? this.lunarLeap,
    iconIndex: iconIndex ?? this.iconIndex,
    gradientIndex: gradientIndex ?? this.gradientIndex,
    imagePath: imagePath != null ? imagePath() : this.imagePath,
    categoryId: categoryId != null ? categoryId() : this.categoryId,
    isPinned: isPinned ?? this.isPinned,
    isArchived: isArchived ?? this.isArchived,
    displayMode: displayMode ?? this.displayMode,
    remindBeforeMinutes: remindBeforeMinutes != null
        ? remindBeforeMinutes()
        : this.remindBeforeMinutes,
    themeId: themeId != null ? themeId() : this.themeId,
    themeJson: themeJson != null ? themeJson() : this.themeJson,
    animationEnabled: animationEnabled != null
        ? animationEnabled()
        : this.animationEnabled,
    animationIntensity: animationIntensity != null
        ? animationIntensity()
        : this.animationIntensity,
    createdAt: createdAt ?? this.createdAt,
  );
}

class Task {
  const Task({
    required this.id,
    required this.title,
    required this.description,
    required this.notes,
    this.startDate,
    this.dueAt,
    required this.hasDueTime,
    required this.priority,
    this.categoryId,
    required this.isCompleted,
    this.completedAt,
    required this.sortOrder,
    required this.repeat,
    this.remindBeforeMinutes,
    required this.isArchived,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String description;
  final String notes;
  final DateTime? startDate;

  /// Deadline. Time-of-day is meaningful only when [hasDueTime].
  final DateTime? dueAt;
  final bool hasDueTime;
  final TaskPriority priority;
  final int? categoryId;
  final bool isCompleted;
  final DateTime? completedAt;
  final int sortOrder;
  final RepeatRule repeat;
  final int? remindBeforeMinutes;
  final bool isArchived;
  final DateTime createdAt;

  bool get isNew => id == 0;

  bool isOverdue(DateTime now) {
    if (isCompleted || dueAt == null) return false;
    final due = dueAt!;
    if (hasDueTime) return due.isBefore(now);
    // Date-only deadline: overdue once that whole day has passed.
    return !now.isBefore(DateTime(due.year, due.month, due.day + 1));
  }

  Task copyWith({
    int? id,
    String? title,
    String? description,
    String? notes,
    DateTime? Function()? startDate,
    DateTime? Function()? dueAt,
    bool? hasDueTime,
    TaskPriority? priority,
    int? Function()? categoryId,
    bool? isCompleted,
    DateTime? Function()? completedAt,
    int? sortOrder,
    RepeatRule? repeat,
    int? Function()? remindBeforeMinutes,
    bool? isArchived,
    DateTime? createdAt,
  }) => Task(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    notes: notes ?? this.notes,
    startDate: startDate != null ? startDate() : this.startDate,
    dueAt: dueAt != null ? dueAt() : this.dueAt,
    hasDueTime: hasDueTime ?? this.hasDueTime,
    priority: priority ?? this.priority,
    categoryId: categoryId != null ? categoryId() : this.categoryId,
    isCompleted: isCompleted ?? this.isCompleted,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
    sortOrder: sortOrder ?? this.sortOrder,
    repeat: repeat ?? this.repeat,
    remindBeforeMinutes: remindBeforeMinutes != null
        ? remindBeforeMinutes()
        : this.remindBeforeMinutes,
    isArchived: isArchived ?? this.isArchived,
    createdAt: createdAt ?? this.createdAt,
  );
}

class Subtask {
  const Subtask({
    required this.id,
    required this.taskId,
    required this.title,
    required this.isDone,
    required this.sortOrder,
  });

  final int id;
  final int taskId;
  final String title;
  final bool isDone;
  final int sortOrder;
}

/// A task together with its checklist.
class TaskWithSubtasks {
  const TaskWithSubtasks(this.task, this.subtasks);
  final Task task;
  final List<Subtask> subtasks;

  int get doneCount => subtasks.where((s) => s.isDone).length;
}

class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.description,
    this.location,
    required this.remindAt,
    required this.repeat,
    required this.advanceMinutes,
    required this.isCompleted,
    this.completedAt,
    this.lunarDay,
    this.lunarMonth,
    required this.leapPolicy,
    required this.missingDayPolicy,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String description;
  final String? location;

  /// First (or next) occurrence.
  final DateTime remindAt;
  final RepeatRule repeat;

  /// Minutes before [remindAt] at which extra notifications fire.
  final List<int> advanceMinutes;
  final bool isCompleted;
  final DateTime? completedAt;

  /// For lunar repeats: the lunar day / month to repeat on.
  final int? lunarDay;
  final int? lunarMonth;
  final LeapMonthPolicy leapPolicy;
  final MissingDayPolicy missingDayPolicy;
  final DateTime createdAt;

  bool get isNew => id == 0;

  Reminder copyWith({
    int? id,
    String? title,
    String? description,
    String? Function()? location,
    DateTime? remindAt,
    RepeatRule? repeat,
    List<int>? advanceMinutes,
    bool? isCompleted,
    DateTime? Function()? completedAt,
    int? Function()? lunarDay,
    int? Function()? lunarMonth,
    LeapMonthPolicy? leapPolicy,
    MissingDayPolicy? missingDayPolicy,
    DateTime? createdAt,
  }) => Reminder(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    location: location != null ? location() : this.location,
    remindAt: remindAt ?? this.remindAt,
    repeat: repeat ?? this.repeat,
    advanceMinutes: advanceMinutes ?? this.advanceMinutes,
    isCompleted: isCompleted ?? this.isCompleted,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
    lunarDay: lunarDay != null ? lunarDay() : this.lunarDay,
    lunarMonth: lunarMonth != null ? lunarMonth() : this.lunarMonth,
    leapPolicy: leapPolicy ?? this.leapPolicy,
    missingDayPolicy: missingDayPolicy ?? this.missingDayPolicy,
    createdAt: createdAt ?? this.createdAt,
  );
}

/// User's own dates on the calendar (birthdays, memorial days...).
class PersonalCalendarEvent {
  const PersonalCalendarEvent({
    required this.id,
    required this.title,
    required this.note,
    required this.date,
    required this.isLunar,
    this.lunarDay,
    this.lunarMonth,
    required this.lunarLeap,
    required this.repeatYearly,
    required this.kind,
  });

  final int id;
  final String title;
  final String note;

  /// Gregorian date of the first occurrence.
  final DateTime date;
  final bool isLunar;
  final int? lunarDay;
  final int? lunarMonth;
  final bool lunarLeap;
  final bool repeatYearly;
  final CalendarEventKind kind;
}
