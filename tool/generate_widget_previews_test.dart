// Renders the launcher-picker preview image of every widget into
// android/app/src/main/res/drawable-nodpi/w_preview_<name>.png.
//
//   flutter test tool/generate_widget_previews_test.dart
//
// The previews use neutral placeholder text (a picker image cannot know the
// user's data) and the real widget palette/layout from widget_previews.dart.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/event_theme/sprite_cache.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/core/widgets_sync/widget_catalog.dart';
import 'package:moment/domain/entities/entities.dart';
import 'package:moment/features/widgets/widget_previews.dart';

final _now = DateTime(2026, 12, 11, 9);

const _names = {
  'CountdownSmallWidget': 'countdown_small',
  'CountdownWideWidget': 'countdown_wide',
  'TodoSmallWidget': 'todo_small',
  'TodoMediumWidget': 'todo_medium',
  'TodoLargeWidget': 'todo_large',
  'ReminderWidget': 'reminder',
  'AllInOneWidget': 'all_in_one',
  'QuickAddWidget': 'quick_add',
  'LunarSmallWidget': 'lunar_small',
  'LunarMediumWidget': 'lunar_medium',
  'LunarLargeWidget': 'lunar_large',
};

Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? 'D:/Long/tools/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> reg(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(
        Future.value(ByteData.sublistView(File('$dir/$f').readAsBytesSync())),
      );
    }
    await l.load();
  }

  AppTheme.fontFamily = 'PreviewRoboto';
  AppTheme.displayFamily = 'PreviewRoboto';
  await reg('PreviewRoboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await reg('MaterialIcons', ['materialicons-regular.otf']);
}

WidgetPreviewData _data() {
  final countdown = Countdown(
    id: 1,
    title: 'Sự kiện của bạn',
    description: '',
    targetAt: _now.add(const Duration(days: 30)),
    isLunar: false,
    lunarLeap: false,
    iconIndex: 4,
    gradientIndex: 0,
    isPinned: false,
    isArchived: false,
    displayMode: CountdownDisplayMode.largeNumber,
    createdAt: _now,
  );
  Task task(String title, int days) => Task(
    id: days,
    title: title,
    description: '',
    notes: '',
    dueAt: _now.add(Duration(days: days)),
    hasDueTime: false,
    priority: TaskPriority.medium,
    isCompleted: false,
    sortOrder: days,
    repeat: RepeatRule.none,
    isArchived: false,
    createdAt: _now,
  );
  return WidgetPreviewData(
    now: _now,
    countdown: countdown,
    openTasks: [
      task('Việc cần làm', 0),
      task('Việc tiếp theo', 1),
      task('Việc khác', 2),
      task('Chuẩn bị tài liệu', 3),
      task('Gọi điện xác nhận', 4),
      task('Mua đồ cần thiết', 5),
      task('Dọn dẹp, sắp xếp', 6),
    ],
    doneToday: 1,
    reminder: Reminder(
      id: 1,
      title: 'Cuộc hẹn kế tiếp',
      description: '',
      location: 'Địa điểm',
      remindAt: _now.add(const Duration(hours: 5)),
      repeat: RepeatRule.none,
      advanceMinutes: const [15],
      isCompleted: false,
      leapPolicy: LeapMonthPolicy.regularOnly,
      missingDayPolicy: MissingDayPolicy.lastDayOfMonth,
      createdAt: _now,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('render launcher preview images', (tester) async {
    await _fonts();
    await tester.runAsync(
      () => SpriteCache.instance.ensure(const ['bell', 'hourglass_not_done']),
    );
    final out = Directory('android/app/src/main/res/drawable-nodpi')
      ..createSync(recursive: true);
    for (final spec in widgetCatalog) {
      final key = GlobalKey();
      final size = WidgetPreview.sizeOf(spec);
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: AppTheme.fontFamily),
          home: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: WidgetPreview(spec: spec, data: _data()),
            ),
          ),
        ),
      );
      // Emoji assets decode asynchronously.
      await tester.runAsync(() async {
        final ctx = tester.element(find.byKey(key));
        for (final f in ['bell', 'hourglass_not_done', 'party_popper']) {
          await precacheImage(AssetImage('assets/emoji/$f.png'), ctx);
        }
      });
      await tester.pump();
      final bytes = await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 3);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      });
      File('${out.path}/w_preview_${_names[spec.androidName]}.png')
          .writeAsBytesSync(bytes!);
    }
    addTearDown(tester.view.reset);
  });
}
