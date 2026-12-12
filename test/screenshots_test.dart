// Golden "screenshot" tests. Regenerate with:
//   flutter test test/screenshots_test.dart --update-goldens
//
// Sample data below exists ONLY in these tests (in-memory database).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/core/widgets/glass.dart';
import 'package:moment/data/providers.dart';
import 'package:moment/domain/entities/entities.dart';
import 'package:moment/main.dart';

import 'helpers.dart';

/// Loads Roboto and the icon font from the Flutter SDK so text and icons
/// render as real glyphs instead of placeholder boxes.
Future<void> _loadFonts() async {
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
  await register('MomentTestRoboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await register('MaterialIcons', ['materialicons-regular.otf']);
}

Countdown _countdown(
  String title,
  DateTime at, {
  bool pinned = false,
  int gradient = 0,
  int icon = 0,
  CountdownDisplayMode mode = CountdownDisplayMode.largeNumber,
}) => Countdown(
  id: 0,
  title: title,
  description: 'Sự kiện được thêm để minh họa giao diện.',
  targetAt: at,
  isLunar: false,
  lunarLeap: false,
  iconIndex: icon,
  gradientIndex: gradient,
  isPinned: pinned,
  isArchived: false,
  displayMode: mode,
  remindBeforeMinutes: 1440,
  createdAt: testNow.subtract(const Duration(days: 30)),
);

Task _task(
  String title,
  TaskPriority p, {
  DateTime? due,
  bool hasTime = false,
}) => Task(
  id: 0,
  title: title,
  description: '',
  notes: '',
  dueAt: due,
  hasDueTime: hasTime,
  priority: p,
  isCompleted: false,
  sortOrder: 0,
  repeat: RepeatRule.none,
  isArchived: false,
  createdAt: testNow,
);

Reminder _reminder(String title, DateTime at, {String? place}) => Reminder(
  id: 0,
  title: title,
  description: '',
  location: place,
  remindAt: at,
  repeat: RepeatRule.none,
  advanceMinutes: const [15],
  isCompleted: false,
  leapPolicy: LeapMonthPolicy.regularOnly,
  missingDayPolicy: MissingDayPolicy.lastDayOfMonth,
  createdAt: testNow,
);

Future<void> _seed(WidgetTester tester, TestApp app) async {
  await tester.runAsync(() async {
    final c = app.container;
    final countdowns = c.read(countdownRepositoryProvider);
    await countdowns.save(
      _countdown(
        'Kỳ nghỉ Tết',
        DateTime(2027, 2, 6),
        pinned: true,
        gradient: 0,
        icon: 4,
      ),
    );
    await countdowns.save(
      _countdown(
        'Du lịch Đà Lạt',
        DateTime(2026, 12, 25, 6),
        gradient: 5,
        icon: 2,
        mode: CountdownDisplayMode.circular,
      ),
    );
    await countdowns.save(
      _countdown(
        'Sinh nhật mẹ',
        DateTime(2027, 1, 15),
        gradient: 2,
        icon: 1,
        mode: CountdownDisplayMode.flipClock,
      ),
    );
    await countdowns.save(
      _countdown(
        'Deadline dự án',
        DateTime(2026, 12, 31),
        gradient: 3,
        icon: 6,
      ),
    );

    final tasks = c.read(taskRepositoryProvider);
    await tasks.save(
      _task(
        'Hoàn thành báo cáo',
        TaskPriority.high,
        due: DateTime(2026, 12, 11, 11),
        hasTime: true,
      ),
      const [],
    );
    await tasks.save(
      _task(
        'Kiểm tra email',
        TaskPriority.medium,
        due: DateTime(2026, 12, 11, 14),
        hasTime: true,
      ),
      const [],
    );
    final doneId = await tasks.save(
      _task(
        'Chuẩn bị thuyết trình',
        TaskPriority.low,
        due: DateTime(2026, 12, 11, 16),
        hasTime: true,
      ),
      const [
        Subtask(id: 0, taskId: 0, title: 'Slide', isDone: true, sortOrder: 0),
        Subtask(id: 0, taskId: 0, title: 'Demo', isDone: false, sortOrder: 1),
      ],
    );
    await tasks.setCompleted(doneId, true);
    await tasks.save(
      _task('Nộp hồ sơ gấp', TaskPriority.urgent, due: DateTime(2026, 12, 9)),
      const [],
    );

    final reminders = c.read(reminderRepositoryProvider);
    await reminders.save(
      _reminder(
        'Họp nhóm dự án',
        DateTime(2026, 12, 11, 14),
        place: 'Phòng họp A',
      ),
    );
    await reminders.save(
      _reminder(
        'Đi đón bé',
        DateTime(2026, 12, 11, 16, 30),
        place: 'Trường mầm non',
      ),
    );
    await reminders.save(
      _reminder(
        'Khám sức khỏe',
        DateTime(2026, 12, 12, 9),
        place: 'Bệnh viện Q.1',
      ),
    );

    await c
        .read(calendarEventRepositoryProvider)
        .save(
          PersonalCalendarEvent(
            id: 0,
            title: 'Giỗ ông nội',
            note: '',
            date: DateTime(2026, 12, 11),
            isLunar: true,
            lunarDay: 3,
            lunarMonth: 11,
            lunarLeap: false,
            repeatYearly: true,
            kind: CalendarEventKind.anniversary,
          ),
        );
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> shot(String name) => expectLater(
    find.byType(MomentApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  testWidgets('splash', (tester) async {
    await pumpApp(tester, prefs: {});
    await tester.pump(const Duration(milliseconds: 1000));
    await shot('01_splash');
    await settle(tester);
  });

  testWidgets('onboarding', (tester) async {
    await pumpApp(tester, prefs: {});
    await settle(tester);
    await shot('02_onboarding');
  });

  testWidgets('dashboard light', (tester) async {
    final app = await pumpApp(tester);
    await _seed(tester, app);
    await settle(tester);
    await shot('03_dashboard_light');
  });

  testWidgets('dashboard dark', (tester) async {
    final app = await pumpApp(
      tester,
      prefs: {'onboarding_done': true, 'theme_mode': 'dark'},
    );
    await _seed(tester, app);
    await settle(tester);
    await shot('04_dashboard_dark');
  });

  testWidgets('quick add sheet', (tester) async {
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.byTooltip('Thêm nhanh'));
    await settle(tester);
    await shot('05_quick_add_sheet');
  });

  testWidgets('settings', (tester) async {
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.text('Cài đặt').last);
    await settle(tester);
    await shot('06_settings');
  });

  testWidgets('countdown list', (tester) async {
    final app = await pumpApp(tester);
    await _seed(tester, app);
    await settle(tester);
    await tester.tap(find.text('Đếm ngược').last);
    await settle(tester);
    await shot('07_countdown_list');
  });

  testWidgets('countdown detail', (tester) async {
    final app = await pumpApp(tester);
    await _seed(tester, app);
    await settle(tester);
    await tester.tap(find.text('Đếm ngược').last);
    await settle(tester);
    await tester.tap(find.text('Kỳ nghỉ Tết').first);
    await settle(tester);
    await shot('08_countdown_detail');
  });

  testWidgets('task list', (tester) async {
    final app = await pumpApp(tester);
    await _seed(tester, app);
    await settle(tester);
    await tester.tap(find.text('Công việc').last);
    await settle(tester);
    await shot('09_task_list');
  });

  testWidgets('calendar month', (tester) async {
    final app = await pumpApp(tester);
    await _seed(tester, app);
    await settle(tester);
    await tester.tap(find.text('Lịch').last);
    await settle(tester);
    await shot('10_calendar_month');
  });

  testWidgets('reminder list', (tester) async {
    final app = await pumpApp(tester);
    await _seed(tester, app);
    await settle(tester);
    await tester.tap(find.text('Xem tất cả').first);
    await settle(tester);
    await shot('11_reminder_list');
  });

  testWidgets('task form', (tester) async {
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.byTooltip('Thêm nhanh'));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(GlassBottomSheet),
        matching: find.text('Công việc'),
      ),
    );
    await settle(tester);
    await shot('12_task_form');
  });

  testWidgets('countdown form', (tester) async {
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.byTooltip('Thêm nhanh'));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(GlassBottomSheet),
        matching: find.text('Đếm ngược'),
      ),
    );
    await settle(tester);
    await shot('13_countdown_form');
  });

  // The gallery draws every shipped widget from the user's own data. Tall
  // surface so all ten previews land in one image.
  for (final dark in [false, true]) {
    testWidgets('widget gallery ${dark ? 'dark' : 'light'}', (tester) async {
      final app = await pumpApp(
        tester,
        size: const Size(1080, 9000),
        prefs: {'onboarding_done': true, if (dark) 'theme_mode': 'dark'},
      );
      await _seed(tester, app);
      await settle(tester);
      await tester.tap(find.text('Cài đặt').last);
      await settle(tester);
      await tester.tap(find.text('Widget màn hình chính'));
      await settle(tester);
      await shot(dark ? '17_widgets_dark' : '16_widgets_light');
    });
  }

  testWidgets('widget gallery with no data shows honest empty states', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1080, 9000));
    await settle(tester);
    await tester.tap(find.text('Cài đặt').last);
    await settle(tester);
    await tester.tap(find.text('Widget màn hình chính'));
    await settle(tester);
    expect(find.text('Chưa có đếm ngược'), findsWidgets);
    expect(find.text('Không có cuộc hẹn sắp tới'), findsOneWidget);
    expect(find.text('Không có việc nào'), findsWidgets);
  });
}
