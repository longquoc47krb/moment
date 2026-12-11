import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/entities.dart';
import '../domain/repositories/repositories.dart';
import 'db/app_database.dart';
import 'repositories/drift_repositories.dart';

/// Overridden in tests with an in-memory database.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
);
final countdownRepositoryProvider = Provider<CountdownRepository>(
  (ref) => DriftCountdownRepository(ref.watch(databaseProvider)),
);
final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => DriftTaskRepository(ref.watch(databaseProvider)),
);
final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => DriftReminderRepository(ref.watch(databaseProvider)),
);
final calendarEventRepositoryProvider = Provider<CalendarEventRepository>(
  (ref) => DriftCalendarEventRepository(ref.watch(databaseProvider)),
);

final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);
final countdownsProvider = StreamProvider<List<Countdown>>(
  (ref) => ref.watch(countdownRepositoryProvider).watchAll(),
);
final tasksProvider = StreamProvider<List<TaskWithSubtasks>>(
  (ref) => ref.watch(taskRepositoryProvider).watchAll(),
);
final remindersProvider = StreamProvider<List<Reminder>>(
  (ref) => ref.watch(reminderRepositoryProvider).watchAll(),
);
final calendarEventsProvider = StreamProvider<List<PersonalCalendarEvent>>(
  (ref) => ref.watch(calendarEventRepositoryProvider).watchAll(),
);

final countdownByIdProvider = StreamProvider.family<Countdown?, int>(
  (ref, id) => ref.watch(countdownRepositoryProvider).watchById(id),
);
final taskByIdProvider = StreamProvider.family<TaskWithSubtasks?, int>(
  (ref, id) => ref.watch(taskRepositoryProvider).watchById(id),
);
final reminderByIdProvider = StreamProvider.family<Reminder?, int>(
  (ref, id) => ref.watch(reminderRepositoryProvider).watchById(id),
);
