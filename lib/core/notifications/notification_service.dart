import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/notifications/notification_planner.dart';

/// Minutes a snoozed notification is postponed.
const int snoozeMinutes = 10;

const _actionDone = 'done';
const _actionSnooze = 'snooze';

/// Delivery side of the notification engine. Faked in tests.
abstract interface class NotificationScheduler {
  /// Makes the set of pending notifications equal to [plan]: stale ones are
  /// cancelled, current ones (re)scheduled. Snoozed notifications survive.
  Future<void> replaceAll(List<PlannedNotification> plan);
}

/// Everything the UI needs from the platform; faked in tests.
abstract interface class NotificationPlatform implements NotificationScheduler {
  Future<NotificationPermissions> permissions();
  Future<void> requestNotificationPermission();
  Future<void> requestExactAlarmPermission();
  Future<int> pendingCount();
  Future<void> showTest();
}

class NotificationPermissions {
  const NotificationPermissions({
    required this.notifications,
    required this.exactAlarms,
  });
  final bool notifications;
  final bool exactAlarms;
}

typedef BackgroundActionHandler = Future<void> Function(
  String action,
  Map<String, dynamic> payload,
);

class LocalNotificationService implements NotificationPlatform {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Called (foreground) with the route to open when a notification is tapped.
  void Function(String route)? onRoute;

  /// Route of the notification that cold-started the app, consumed once.
  String? launchRoute;

  /// Initialises timezone data and the plugin. Safe to call repeatedly, and
  /// from a background isolate (pass the handler for action buttons).
  Future<void> init({
    DidReceiveNotificationResponseCallback? onResponse,
    DidReceiveBackgroundNotificationResponseCallback? onBackground,
  }) async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('Timezone lookup failed, using UTC offset fallback: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: onResponse ?? _onResponse,
      onDidReceiveBackgroundNotificationResponse: onBackground,
    );
    _ready = true;
  }

  Future<void> captureLaunchRoute() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      final payload = details!.notificationResponse?.payload;
      final route = routeFromPayload(payload);
      if (route != null) launchRoute = route;
    }
  }

  void _onResponse(NotificationResponse r) {
    handleResponse(r, onRoute: onRoute);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<NotificationPermissions> permissions() async {
    final a = _android;
    return NotificationPermissions(
      notifications: await a?.areNotificationsEnabled() ?? false,
      exactAlarms: await a?.canScheduleExactNotifications() ?? false,
    );
  }

  @override
  Future<void> requestNotificationPermission() async {
    await _android?.requestNotificationsPermission();
  }

  @override
  Future<void> requestExactAlarmPermission() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<int> pendingCount() async =>
      (await _plugin.pendingNotificationRequests()).length;

  NotificationDetails _details(
    NotificationKind kind, {
    required bool canComplete,
  }) {
    final (id, name) = switch (kind) {
      NotificationKind.reminder => ('moment_reminders', 'Nhắc hẹn'),
      NotificationKind.task => ('moment_tasks', 'Công việc'),
      NotificationKind.countdown => ('moment_countdowns', 'Đếm ngược'),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        channelDescription: 'Thông báo $name của Moment',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        ticker: 'Moment',
        actions: [
          if (canComplete)
            const AndroidNotificationAction(_actionDone, 'Hoàn thành'),
          const AndroidNotificationAction(
            _actionSnooze,
            'Hoãn $snoozeMinutes phút',
          ),
        ],
      ),
    );
  }

  Future<AndroidScheduleMode> _mode() async {
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  @override
  Future<void> replaceAll(List<PlannedNotification> plan) async {
    final pending = await _plugin.pendingNotificationRequests();
    final keep = {for (final n in plan) n.id};
    for (final p in pending) {
      final isSnooze = _decode(p.payload)?['s'] == true;
      if (!isSnooze && !keep.contains(p.id)) {
        await _plugin.cancel(id: p.id);
      }
    }
    final mode = await _mode();
    for (final n in plan) {
      await _plugin.zonedSchedule(
        id: n.id,
        title: n.title,
        body: n.body.isEmpty ? null : n.body,
        scheduledDate: tz.TZDateTime.from(n.when, tz.local),
        notificationDetails: _details(n.kind, canComplete: n.canComplete),
        androidScheduleMode: mode,
        payload: n.payload,
      );
    }
  }

  /// Schedules [payload] again in [snoozeMinutes] minutes.
  Future<void> snooze(Map<String, dynamic> payload) async {
    final kind = NotificationKind.values.firstWhere(
      (k) => k.name == payload['k'],
      orElse: () => NotificationKind.reminder,
    );
    final entityId = (payload['i'] as num?)?.toInt() ?? 0;
    final when = DateTime.now().add(const Duration(minutes: snoozeMinutes));
    await _plugin.zonedSchedule(
      id: stableId('snooze:${kind.name}:$entityId'),
      title: payload['t'] as String?,
      body: 'Nhắc lại · ${payload['b'] ?? ''}',
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details(kind, canComplete: payload['c'] == true),
      androidScheduleMode: await _mode(),
      payload: jsonEncode({...payload, 's': true}),
    );
  }

  /// Fires immediately so users can verify delivery works on their device.
  @override
  Future<void> showTest() => _plugin.show(
    id: 1,
    title: 'Moment',
    body: 'Thông báo hoạt động bình thường.',
    notificationDetails: _details(
      NotificationKind.reminder,
      canComplete: false,
    ),
  );
}

Map<String, dynamic>? _decode(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final v = jsonDecode(payload);
    return v is Map<String, dynamic> ? v : null;
  } catch (_) {
    return null;
  }
}

/// Route to open for a notification [payload], or null if it has none.
String? routeFromPayload(String? payload) {
  final m = _decode(payload);
  if (m == null) return null;
  final id = (m['i'] as num?)?.toInt();
  if (id == null) return null;
  return switch (m['k']) {
    'reminder' => '/reminders/$id/edit',
    'task' => '/tasks/$id',
    'countdown' => '/countdown/$id',
    _ => null,
  };
}

/// Handles a tap or action button. Used by the foreground callback; the
/// background entry point in `background.dart` handles the same actions.
Future<void> handleResponse(
  NotificationResponse r, {
  void Function(String route)? onRoute,
}) async {
  final payload = _decode(r.payload);
  if (payload == null) return;
  switch (r.actionId) {
    case _actionSnooze:
      await LocalNotificationService.instance.snooze(payload);
    case _actionDone:
      await completeFromNotification(payload);
    default:
      final route = routeFromPayload(r.payload);
      if (route != null) onRoute?.call(route);
  }
}

/// Set by the app at start-up (and the background isolate) so the service
/// stays free of data-layer imports.
Future<void> Function(Map<String, dynamic> payload) completeFromNotification = (
  _,
) async {};

@visibleForTesting
Map<String, dynamic>? decodePayload(String? p) => _decode(p);

const notificationActionDone = _actionDone;
const notificationActionSnooze = _actionSnooze;
