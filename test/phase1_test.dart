import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/settings/settings_providers.dart';
import 'package:moment/core/widgets/countdown_display.dart';
import 'package:moment/features/dashboard/dashboard_page.dart';

import 'helpers.dart';

void main() {
  group('CountdownParts', () {
    test('splits duration into d/h/m/s', () {
      final p = CountdownParts.fromDuration(
        const Duration(days: 12, hours: 8, minutes: 24, seconds: 36),
      );
      expect([p.days, p.hours, p.minutes, p.seconds], [12, 8, 24, 36]);
      expect(p.isPast, isFalse);
    });

    test('negative duration is flagged as past', () {
      final p = CountdownParts.fromDuration(const Duration(hours: -2));
      expect(p.isPast, isTrue);
      expect(p.hours, 2);
    });
  });

  group('dashboard helpers', () {
    test('greeting by hour', () {
      expect(greetingFor(DateTime(2026, 1, 1, 8)), 'Chào buổi sáng!');
      expect(greetingFor(DateTime(2026, 1, 1, 12)), 'Chào buổi trưa!');
      expect(greetingFor(DateTime(2026, 1, 1, 15)), 'Chào buổi chiều!');
      expect(greetingFor(DateTime(2026, 1, 1, 21)), 'Chào buổi tối!');
    });

    test('Vietnamese weekday', () {
      expect(
        formatVietnameseDate(DateTime(2026, 12, 11)),
        'Thứ 6, 11 tháng 12',
      );
      expect(
        formatVietnameseDate(DateTime(2026, 12, 13)),
        'Chủ Nhật, 13 tháng 12',
      );
    });
  });

  group('app flow', () {
    testWidgets('first launch goes splash -> onboarding -> dashboard', (
      tester,
    ) async {
      await pumpApp(tester, prefs: {});
      expect(find.text('Moment'), findsOneWidget);
      await settle(tester);
      expect(find.text('Đếm ngược sự kiện'), findsOneWidget);

      await tester.tap(find.text('Bỏ qua'));
      await settle(tester);
      expect(find.text('Chưa có sự kiện đếm ngược'), findsOneWidget);
    });

    testWidgets('Aurora Dark is the default theme', (tester) async {
      final app = await pumpApp(tester, prefs: {'onboarding_done': true});
      await settle(tester);
      expect(app.container.read(themeModeProvider), ThemeMode.dark);
    });

    testWidgets('returning user skips onboarding; theme persists', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await settle(tester);
      expect(find.text('Chưa có sự kiện đếm ngược'), findsOneWidget);

      await tester.tap(find.text('Cài đặt').last);
      await settle(tester);
      await tester.tap(find.text('Sáng'));
      await settle(tester);
      expect(app.container.read(themeModeProvider), ThemeMode.light);
      expect(
        app.container.read(sharedPrefsProvider).getString('theme_mode'),
        'light',
      );
    });

    testWidgets('FAB opens quick-add sheet with all four options', (
      tester,
    ) async {
      await pumpApp(tester);
      await settle(tester);
      await tester.tap(find.byTooltip('Thêm nhanh'));
      await settle(tester);
      expect(find.text('Công việc'), findsWidgets);
      expect(find.text('Nhắc hẹn'), findsWidgets);
      expect(find.text('Đếm ngược'), findsWidgets);
      expect(find.textContaining('Sự kiện lịch'), findsOneWidget);
    });
  });
}
