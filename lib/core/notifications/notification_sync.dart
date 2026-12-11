import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/drift_repositories.dart';
import '../../domain/notifications/notification_planner.dart';
import '../clock.dart';
import '../settings/settings_providers.dart';
import 'notification_service.dart';

final notificationPlatformProvider = Provider<NotificationPlatform>(
  (ref) => LocalNotificationService.instance,
);

final notificationPermissionsProvider =
    FutureProvider.autoDispose<NotificationPermissions>(
      (ref) => ref.watch(notificationPlatformProvider).permissions(),
    );

/// Reads everything from [db], computes the plan and applies it.
/// Shared by the foreground app, the notification action handler and the
/// WorkManager job.
Future<int> syncNotificationsFromDb({
  required AppDatabase db,
  required NotificationScheduler scheduler,
  required bool enabled,
  DateTime? now,
}) async {
  final plan = enabled
      ? planNotifications(
          now: now ?? DateTime.now(),
          reminders: await DriftReminderRepository(db).watchAll().first,
          tasks: await DriftTaskRepository(db).watchAll().first,
          countdowns: await DriftCountdownRepository(db).watchAll().first,
        )
      : const <PlannedNotification>[];
  await scheduler.replaceAll(plan);
  return plan.length;
}

/// Marks the entity behind a notification as completed.
Future<void> completeEntityFromPayload(
  AppDatabase db,
  Map<String, dynamic> payload,
) async {
  final id = (payload['i'] as num?)?.toInt();
  if (id == null) return;
  switch (payload['k']) {
    case 'reminder':
      await DriftReminderRepository(db).setCompleted(id, true);
    case 'task':
      await DriftTaskRepository(db).setCompleted(id, true);
  }
}

/// Keeps scheduled notifications in step with the database: watched once at
/// app start, it re-plans (debounced) whenever reminders, tasks, countdowns
/// or the master switch change.
final notificationSyncProvider = Provider<void>((ref) {
  final enabled = ref.watch(notificationsEnabledProvider);
  final reminders = ref.watch(remindersProvider);
  final tasks = ref.watch(tasksProvider);
  final countdowns = ref.watch(countdownsProvider);
  final scheduler = ref.watch(notificationPlatformProvider);
  final clock = ref.watch(clockProvider);
  final queue = ref.watch(_syncQueueProvider);

  if (!reminders.hasValue || !tasks.hasValue || !countdowns.hasValue) return;

  final timer = Timer(const Duration(milliseconds: 400), () {
    final plan = enabled
        ? planNotifications(
            now: clock(),
            reminders: reminders.requireValue,
            tasks: tasks.requireValue,
            countdowns: countdowns.requireValue,
          )
        : const <PlannedNotification>[];
    queue.tail = queue.tail.then((_) async {
      try {
        await scheduler.replaceAll(plan);
      } catch (e, st) {
        debugPrint('Notification sync failed: $e\n$st');
      }
    });
  });
  ref.onDispose(timer.cancel);
});

/// Serialises scheduler calls so two syncs never interleave.
class _SyncQueue {
  Future<void> tail = Future.value();
}

final _syncQueueProvider = Provider<_SyncQueue>((ref) => _SyncQueue());
