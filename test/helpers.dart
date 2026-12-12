import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:moment/core/clock.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/core/event_theme/sprite_cache.dart';
import 'package:moment/domain/event_theme/event_theme.dart';
import 'package:moment/core/widgets/emoji.dart';
import 'package:moment/core/notifications/notification_service.dart';
import 'package:moment/core/notifications/notification_sync.dart';
import 'package:moment/domain/notifications/notification_planner.dart';
import 'package:moment/core/settings/settings_providers.dart';
import 'package:moment/core/ticker.dart';
import 'package:moment/core/widgets_sync/widget_art.dart';
import 'package:moment/core/widgets_sync/widget_sync.dart';
import 'package:moment/data/db/app_database.dart';
import 'package:moment/data/providers.dart';
import 'package:moment/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Friday 11 Dec 2026, 09:00 — the fixed "now" used across UI tests.
final testNow = DateTime(2026, 12, 11, 9);

class TestApp {
  TestApp(this.container, this.db);
  final ProviderContainer container;
  final AppDatabase db;
}

/// Boots the real app with an in-memory database, fixed clock and no timers.
Future<TestApp> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {
    'onboarding_done': true,
    'theme_mode': 'light',
  },
  Size size = const Size(1080, 2400),
  double dpr = 2.75,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);

  // A running animation clock never lets pumpAndSettle finish, so UI tests
  // render the still themed frame unless a test turns animation back on.
  SharedPreferences.setMockInitialValues({
    'event_anim_enabled': false,
    ...prefs,
  });
  await initializeDateFormatting('vi');
  final sp = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());

  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(sp),
      notificationPlatformProvider.overrideWithValue(
        FakeNotificationPlatform(),
      ),
      widgetSinkProvider.overrideWithValue(FakeWidgetSink()),
      widgetArtRendererProvider.overrideWithValue(const NoWidgetArtRenderer()),
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(() => testNow),
      minuteTickProvider.overrideWith((ref) => Stream.value(testNow)),
      secondTickProvider.overrideWith((ref) => Stream.value(testNow)),
    ],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });

  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const MomentApp()),
  );
  // Emoji PNGs decode asynchronously; load them so frames/goldens show them.
  await tester.runAsync(() async {
    final context = tester.element(find.byType(MaterialApp));
    for (final e in Emoji.values) {
      await precacheImage(AssetImage(e.asset), context);
    }
  });
  // Theme sprites are cached globally; loading them up front keeps goldens
  // independent of test order.
  await tester.runAsync(
    () => SpriteCache.instance.ensure({
      for (final t in builtInThemes) ...t.sprites,
    }),
  );
  await tester.pump();
  return TestApp(container, db);
}

/// Waits for splash navigation and database streams to settle.
Future<void> settle(WidgetTester tester) async {
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

/// Records what would have been scheduled; no platform channels in tests.
class FakeNotificationPlatform implements NotificationPlatform {
  List<PlannedNotification> plan = const [];
  int syncs = 0;

  @override
  Future<void> replaceAll(List<PlannedNotification> p) async {
    plan = p;
    syncs++;
  }

  @override
  Future<NotificationPermissions> permissions() async =>
      const NotificationPermissions(notifications: true, exactAlarms: true);
  @override
  Future<void> requestNotificationPermission() async {}
  @override
  Future<void> requestExactAlarmPermission() async {}
  @override
  Future<int> pendingCount() async => plan.length;
  @override
  Future<void> showTest() async {}
}

class FakeWidgetSink implements WidgetSink {
  Map<String, Object?>? last;
  int publishes = 0;

  @override
  Future<void> publish(Map<String, Object?> snapshot) async {
    last = snapshot;
    publishes++;
  }
}

/// Loads Roboto and the icon font from the Flutter SDK so text and icons
/// render as real glyphs instead of placeholder boxes.
Future<void> loadTestFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? 'D:/Long/tools/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> register(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('$dir/$f');
      if (!file.existsSync())
        throw StateError('Missing font file: ${file.path}');
      loader.addFont(
        Future.value(ByteData.sublistView(file.readAsBytesSync())),
      );
    }
    await loader.load();
  }

  // flutter_test maps the family name "Roboto" to a placeholder font, so the
  // real font is registered under another name and selected via AppTheme.
  AppTheme.fontFamily = 'MomentTestRoboto';
  AppTheme.displayFamily = 'MomentTestRoboto';
  await register('MomentTestRoboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await register('MaterialIcons', ['materialicons-regular.otf']);
}
