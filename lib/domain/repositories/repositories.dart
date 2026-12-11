import '../entities/entities.dart';

abstract interface class CategoryRepository {
  Stream<List<Category>> watchAll();
}

abstract interface class CountdownRepository {
  Stream<List<Countdown>> watchAll();
  Stream<Countdown?> watchById(int id);

  /// Inserts when `countdown.isNew`, otherwise updates. Returns the id.
  Future<int> save(Countdown countdown);
  Future<void> delete(int id);
  Future<void> setPinned(int id, bool pinned);
  Future<void> setArchived(int id, bool archived);

  /// Creates a copy titled "<title> (bản sao)" and returns its id.
  Future<int> duplicate(int id);
}

abstract interface class TaskRepository {
  Stream<List<TaskWithSubtasks>> watchAll();
  Stream<TaskWithSubtasks?> watchById(int id);

  /// Saves the task and replaces its checklist with [subtasks].
  Future<int> save(Task task, List<Subtask> subtasks);
  Future<void> delete(int id);

  /// Completes/uncompletes. Completing a repeating task also creates the next
  /// occurrence.
  Future<void> setCompleted(int id, bool completed);
  Future<void> setSubtaskDone(int subtaskId, bool done);
  Future<void> setArchived(int id, bool archived);

  /// Persists a manual order (drag & drop).
  Future<void> reorder(List<int> orderedIds);
}

abstract interface class ReminderRepository {
  Stream<List<Reminder>> watchAll();
  Stream<Reminder?> watchById(int id);
  Future<int> save(Reminder reminder);
  Future<void> delete(int id);

  /// Completing a repeating reminder advances it to its next occurrence;
  /// a one-off reminder is marked completed.
  Future<void> setCompleted(int id, bool completed);
}

abstract interface class CalendarEventRepository {
  Stream<List<PersonalCalendarEvent>> watchAll();
  Future<int> save(PersonalCalendarEvent event);
  Future<void> delete(int id);
}
