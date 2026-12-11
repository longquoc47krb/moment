import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../data/db/app_database.dart';
import '../settings/settings_providers.dart';
import 'notification_service.dart';
import 'notification_sync.dart';

const _periodicTaskName = 'moment.notification.resync';

/// Runs in a background isolate when the user taps "Hoàn thành" or
/// "Hoãn" on a notification while the app is not in the foreground.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(NotificationResponse r) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  await LocalNotificationService.instance.init();
  completeFromNotification = (payload) async {
    final db = AppDatabase();
    try {
      await completeEntityFromPayload(db, payload);
      final prefs = await SharedPreferences.getInstance();
      await syncNotificationsFromDb(
        db: db,
        scheduler: LocalNotificationService.instance,
        enabled: prefs.getBool(kNotificationsEnabledKey) ?? true,
      );
    } finally {
      await db.close();
    }
  };
  await handleResponse(r);
}

/// WorkManager entry point: re-plans notifications even if the app was not
/// opened (rolls repeating items forward, recovers after reboot or a
/// timezone change).
@pragma('vm:entry-point')
void workmanagerDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    await LocalNotificationService.instance.init();
    final db = AppDatabase();
    try {
      final prefs = await SharedPreferences.getInstance();
      await syncNotificationsFromDb(
        db: db,
        scheduler: LocalNotificationService.instance,
        enabled: prefs.getBool(kNotificationsEnabledKey) ?? true,
      );
      return true;
    } catch (e) {
      debugPrint('Background resync failed: $e');
      return false;
    } finally {
      await db.close();
    }
  });
}

/// Initialises notifications and the periodic safety-net job. Call from main().
Future<void> bootstrapNotifications() async {
  final service = LocalNotificationService.instance;
  await service.init(onBackground: notificationBackgroundHandler);
  await service.captureLaunchRoute();
  await Workmanager().initialize(workmanagerDispatcher);
  await Workmanager().registerPeriodicTask(
    _periodicTaskName,
    _periodicTaskName,
    frequency: const Duration(hours: 12),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}
