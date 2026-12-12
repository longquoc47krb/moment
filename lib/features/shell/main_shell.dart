import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/bottom_nav.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass.dart';
import '../calendar/calendar_page.dart' show calendarSelectedDayProvider;
import '../calendar/personal_event_sheet.dart';

const _navItems = [
  NavItemData('Tổng quan', Icons.home_outlined, Icons.home_rounded),
  NavItemData('Công việc', Icons.check_box_outlined, Icons.check_box_rounded),
  NavItemData('Lịch', Icons.calendar_month_outlined, Icons.calendar_month),
  NavItemData('Đếm ngược', Icons.timer_outlined, Icons.timer),
  NavItemData('Cài đặt', Icons.settings_outlined, Icons.settings),
];

const _tasksIndex = 1;
const _calendarIndex = 2;
const _settingsIndex = 4;

/// Floating quick-add sheet. [date], when given, pre-fills the new item's day.
void showQuickAddSheet(BuildContext context, {DateTime? date}) {
  final query = date == null ? '' : '?date=${date.toIso8601String()}';
  final router = GoRouter.of(context);
  final rootContext = context;

  Widget tile(IconData icon, Color color, String label, VoidCallback go) =>
      Builder(
        builder: (sheetContext) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color),
          ),
          title: Text(
            label,
            style: Theme.of(sheetContext).textTheme.titleMedium,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () {
            Navigator.of(sheetContext).pop();
            go();
          },
        ),
      );

  GlassBottomSheet.show<void>(
    context,
    title: date == null ? 'Thêm nhanh' : 'Thêm vào ngày đã chọn',
    child: Column(
      children: [
        tile(
          Icons.check_circle_outline_rounded,
          MomentColors.mint,
          'Công việc',
          () => router.push('/tasks/new$query'),
        ),
        tile(
          Icons.notifications_none_rounded,
          MomentColors.secondary,
          'Nhắc hẹn',
          () => router.push('/reminders/new$query'),
        ),
        tile(
          Icons.timer_outlined,
          MomentColors.primary,
          'Đếm ngược',
          () => router.push('/countdown/new$query'),
        ),
        tile(
          Icons.event_note_rounded,
          MomentColors.holiday,
          'Sự kiện lịch (sinh nhật, ngày giỗ…)',
          () {
            if (rootContext.mounted) {
              showPersonalEventSheet(rootContext, date: date ?? DateTime.now());
            }
          },
        ),
      ],
    ),
  );
}

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = shell.currentIndex;
    return MomentBackground(
      // Calendar and To-do sit on the Liquid Glass background.
      liquid: index == _calendarIndex || index == _tasksIndex,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: shell,
        floatingActionButton: index == _settingsIndex
            ? null
            : MomentFab(
                tooltip: 'Thêm nhanh',
                onPressed: () => showQuickAddSheet(
                  context,
                  date: index == _calendarIndex
                      ? ref.read(calendarSelectedDayProvider)
                      : null,
                ),
              ),
        bottomNavigationBar: CustomBottomNavigation(
          items: _navItems,
          currentIndex: index,
          onTap: (i) => shell.goBranch(i, initialLocation: i == index),
        ),
      ),
    );
  }
}
