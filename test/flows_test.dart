import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/widgets/glass.dart';
import 'package:moment/core/widgets/indicators.dart';
import 'package:moment/domain/entities/entities.dart';

import 'helpers.dart';

Finder inSheet(Finder f) =>
    find.descendant(of: find.byType(GlassBottomSheet), matching: f);

Future<void> openQuickAdd(WidgetTester tester, String option) async {
  await tester.tap(find.byTooltip('Thêm nhanh'));
  await settle(tester);
  await tester.tap(inSheet(find.text(option)));
  await settle(tester);
}

void main() {
  testWidgets('create a countdown through the form and see it in the list', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await settle(tester);

    await openQuickAdd(tester, 'Đếm ngược');
    expect(find.text('Tạo đếm ngược'), findsOneWidget);

    // Saving without a title is rejected by validation.
    await tester.tap(find.text('Lưu'));
    await settle(tester);
    expect(find.text('Vui lòng nhập nội dung'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Kỳ nghỉ Tết');
    await tester.tap(find.text('Lưu'));
    await settle(tester);

    final rows = await tester.runAsync(
      () => app.db.select(app.db.countdowns).get(),
    );
    expect(rows!.single.title, 'Kỳ nghỉ Tết');

    await tester.tap(find.text('Đếm ngược').last);
    await settle(tester);
    expect(find.text('Kỳ nghỉ Tết'), findsOneWidget);
  });

  testWidgets('quick-add a task, then complete it from the list', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await settle(tester);

    await tester.tap(find.text('Công việc').last);
    await settle(tester);
    expect(find.text('Không có công việc'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Thêm công việc nhanh…'),
      'Mua sữa',
    );
    await tester.tap(find.byTooltip('Thêm'));
    await settle(tester);
    expect(find.text('Mua sữa'), findsOneWidget);

    await tester.tap(find.byType(TaskCheckbox).first);
    await settle(tester);
    final t = await tester.runAsync(() => app.db.select(app.db.tasks).get());
    expect(t!.single.isCompleted, isTrue);
    expect(t.single.title, 'Mua sữa');
  });

  testWidgets('create a reminder and find it in the reminder list', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await settle(tester);

    await openQuickAdd(tester, 'Nhắc hẹn');
    expect(find.text('Tạo nhắc hẹn'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Họp nhóm');
    await tester.tap(find.text('Lưu'));
    await settle(tester);

    final rows = await tester.runAsync(
      () => app.db.select(app.db.reminders).get(),
    );
    expect(rows!.single.title, 'Họp nhóm');
    expect(rows.single.repeat, RepeatRule.none);

    // Dashboard shows it as upcoming, and "Xem tất cả" opens the list.
    await tester.tap(find.text('Xem tất cả').first);
    await settle(tester);
    expect(find.text('Họp nhóm'), findsOneWidget);
  });

  testWidgets('personal lunar event is saved and shown on the calendar', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await settle(tester);

    await tester.tap(find.text('Lịch').last);
    await settle(tester);
    // 11/12/2026 is 3/11 (âm lịch) of Bính Ngọ: month 11 began on 9/12.
    expect(find.textContaining('3 tháng một năm Bính Ngọ'), findsOneWidget);

    await openQuickAdd(tester, 'Sự kiện lịch (sinh nhật, ngày giỗ…)');
    await tester.enterText(
      inSheet(find.byType(TextField)).first,
      'Giỗ ông nội',
    );
    await tester.tap(find.text('Lưu'));
    await settle(tester);

    final rows = await tester.runAsync(
      () => app.db.select(app.db.personalCalendarEvents).get(),
    );
    expect(rows!.single.title, 'Giỗ ông nội');
    expect(find.text('Giỗ ông nội'), findsWidgets);
  });

  testWidgets('calendar switches between month, week and day views', (
    tester,
  ) async {
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.text('Lịch').last);
    await settle(tester);

    expect(find.text('Tháng 12, 2026'), findsOneWidget);
    await tester.tap(find.text('Tuần'));
    await settle(tester);
    expect(find.text('7/12 – 13/12/2026'), findsOneWidget);
    await tester.tap(find.text('Ngày'));
    await settle(tester);
    expect(find.text('11/12/2026'), findsOneWidget);
    expect(find.textContaining('Ngày '), findsWidgets);
  });
}
