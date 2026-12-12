import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/drift_repositories.dart';
import '../clock.dart';
import '../notifications/notification_service.dart';
import '../notifications/notification_sync.dart';
import '../settings/settings_providers.dart';
import '../event_theme/event_theme_providers.dart';
import '../../domain/event_theme/event_theme.dart';
import 'widget_art.dart';
import 'widget_catalog.dart';
import 'widget_snapshot.dart';

const _androidPackage = 'com.moment.moment';
const _snapshotKey = 'snapshot';

/// Where snapshots go. Faked in tests.
abstract interface class WidgetSink {
  Future<void> publish(Map<String, Object?> snapshot);
}

class HomeWidgetSink implements WidgetSink {
  const HomeWidgetSink();

  @override
  Future<void> publish(Map<String, Object?> snapshot) async {
    await HomeWidget.saveWidgetData<String>(_snapshotKey, jsonEncode(snapshot));
    for (final w in widgetCatalog) {
      await HomeWidget.updateWidget(
        qualifiedAndroidName: '$_androidPackage.${w.androidName}',
      );
    }
  }
}

final widgetSinkProvider = Provider<WidgetSink>(
  (ref) => const HomeWidgetSink(),
);

final widgetArtRendererProvider = Provider<WidgetArtRenderer>(
  (ref) => const FileWidgetArtRenderer(),
);

/// Reads the database and publishes a fresh snapshot.
///
/// Artwork is only *referenced* here (the files are written by the app's main
/// isolate), so a checkbox tapped from a widget keeps the themed background.
Future<void> syncWidgetsFromDb({
  required AppDatabase db,
  required WidgetSink sink,
  required bool officialHolidays,
  required bool traditionalHolidays,
  WidgetArtSettings? art,
  DateTime? now,
}) async {
  await sink.publish(
    buildWidgetSnapshot(
      art: art,
      now: now ?? DateTime.now(),
      countdowns: await DriftCountdownRepository(db).watchAll().first,
      tasks: await DriftTaskRepository(db).watchAll().first,
      reminders: await DriftReminderRepository(db).watchAll().first,
      events: await DriftCalendarEventRepository(db).watchAll().first,
      officialHolidays: officialHolidays,
      traditionalHolidays: traditionalHolidays,
    ),
  );
}

/// Keeps the home-screen widgets in step with the database (debounced).
final widgetSyncProvider = Provider<void>((ref) {
  final countdowns = ref.watch(countdownsProvider);
  final tasks = ref.watch(tasksProvider);
  final reminders = ref.watch(remindersProvider);
  final events = ref.watch(calendarEventsProvider);
  final official = ref.watch(officialHolidaysProvider);
  final traditional = ref.watch(traditionalHolidaysProvider);
  final sink = ref.watch(widgetSinkProvider);
  final clock = ref.watch(clockProvider);
  final art = WidgetArtSettings(
    defaultTheme: ref.watch(defaultThemeProvider),
    animated: ref.watch(animationsEnabledProvider),
  );
  final renderer = ref.watch(widgetArtRendererProvider);

  if (!countdowns.hasValue ||
      !tasks.hasValue ||
      !reminders.hasValue ||
      !events.hasValue) {
    return;
  }
  final timer = Timer(const Duration(milliseconds: 600), () async {
    try {
      // A failed render must never stop the data from reaching the widgets.
      try {
        await renderer.sync(
          widgetCountdowns(countdowns.requireValue, dateOnlyOf(clock())),
          clock(),
          art,
        );
      } catch (e) {
        debugPrint('Widget artwork failed: $e');
      }
      await sink.publish(
        buildWidgetSnapshot(
          art: art,
          now: clock(),
          countdowns: countdowns.requireValue,
          tasks: tasks.requireValue,
          reminders: reminders.requireValue,
          events: events.requireValue,
          officialHolidays: official,
          traditionalHolidays: traditional,
        ),
      );
    } catch (e) {
      debugPrint('Widget sync failed: $e');
    }
  });
  ref.onDispose(timer.cancel);
});

DateTime dateOnlyOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Route for a `moment://…` link carried by a widget tap, or null.
String? routeFromWidgetUri(Uri? uri) {
  if (uri == null || uri.scheme != 'moment') return null;
  final seg = uri.pathSegments;
  switch (uri.host) {
    case 'countdown' when seg.length == 2 && seg[1] == 'edit':
      return '/countdown/${seg.first}/edit';
    case 'countdown' when seg.isNotEmpty:
      return '/countdown/${seg.first}';
    case 'task' when seg.isNotEmpty:
      return '/tasks/${seg.first}';
    case 'reminder' when seg.isNotEmpty:
      return '/reminders/${seg.first}/edit';
    case 'new' when seg.isNotEmpty:
      return switch (seg.first) {
        'task' => '/tasks/new',
        'reminder' => '/reminders/new',
        'countdown' => '/countdown/new',
        _ => null,
      };
    case 'countdowns':
      return '/countdown';
    case 'calendar':
      return '/calendar';
    case 'tasks':
      return '/tasks';
  }
  return null;
}

/// Runs in a background isolate when a widget checkbox is tapped
/// (`moment://complete/task/<id>`), without opening the app.
@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  if (uri == null || uri.scheme != 'moment' || uri.host != 'complete') return;
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final seg = uri.pathSegments;
  if (seg.length < 2) return;
  final id = int.tryParse(seg[1]);
  if (id == null) return;
  final db = AppDatabase();
  try {
    if (seg[0] == 'task') {
      await DriftTaskRepository(db).setCompleted(id, true);
    }
    final prefs = await SharedPreferences.getInstance();
    await syncWidgetsFromDb(
      db: db,
      sink: const HomeWidgetSink(),
      officialHolidays: prefs.getBool('holidays_official') ?? true,
      traditionalHolidays: prefs.getBool('holidays_traditional') ?? true,
      art: WidgetArtSettings(
        defaultTheme: prefs.getString('event_default_theme') ?? themeAuto,
        animated: prefs.getBool('event_anim_enabled') ?? true,
      ),
    );
    await LocalNotificationService.instance.init();
    await syncNotificationsFromDb(
      db: db,
      scheduler: LocalNotificationService.instance,
      enabled: prefs.getBool(kNotificationsEnabledKey) ?? true,
    );
  } finally {
    await db.close();
  }
}
