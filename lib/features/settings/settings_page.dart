import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/notifications/notification_sync.dart';
import '../../core/settings/settings_providers.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/glass.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = context.palette;
    final mode = ref.watch(themeModeProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          MomentDims.screenPadding,
          MomentDims.md,
          MomentDims.screenPadding,
          120,
        ),
        children: [
          Text('Cài đặt', style: theme.textTheme.headlineMedium),
          const SizedBox(height: MomentDims.lg),
          Text(
            'Giao diện',
            style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: MomentDims.sm),
          GlassCard(
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.light, label: Text('Sáng')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Tối')),
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Hệ thống'),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (s) =>
                    ref.read(themeModeProvider.notifier).set(s.first),
              ),
            ),
          ),
          const SizedBox(height: MomentDims.lg),
          const _NotificationSection(),
          const SizedBox(height: MomentDims.lg),
          Text(
            'Ngày lễ trên lịch',
            style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: MomentDims.sm),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Ngày lễ chính thức'),
                    subtitle: const Text('Tết, 30/4, 1/5, 2/9, Giỗ Tổ'),
                    value: ref.watch(officialHolidaysProvider),
                    onChanged: (v) =>
                        ref.read(officialHolidaysProvider.notifier).set(v),
                  ),
                  SwitchListTile(
                    title: const Text('Ngày truyền thống'),
                    subtitle: const Text('Rằm, Đoan Ngọ, Vu Lan, Trung Thu…'),
                    value: ref.watch(traditionalHolidaysProvider),
                    onChanged: (v) =>
                        ref.read(traditionalHolidaysProvider.notifier).set(v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: MomentDims.lg),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                leading: const Icon(Icons.widgets_outlined),
                title: const Text('Widget màn hình chính'),
                subtitle: const Text(
                  '10 widget: đếm ngược, công việc, lịch âm…',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/widgets'),
              ),
            ),
          ),
          const SizedBox(height: MomentDims.md),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('Giới thiệu ứng dụng'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'Moment',
                  applicationVersion: '1.0.0',
                  applicationLegalese: 'Quản lý thời gian cá nhân, offline.',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationSection extends ConsumerWidget {
  const _NotificationSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = context.palette;
    final enabled = ref.watch(notificationsEnabledProvider);
    final perms = ref.watch(notificationPermissionsProvider).value;
    final platform = ref.read(notificationPlatformProvider);

    Future<void> request(Future<void> Function() action) async {
      await action();
      ref.invalidate(notificationPermissionsProvider);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thông báo',
          style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
        ),
        const SizedBox(height: MomentDims.sm),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Bật thông báo'),
                  subtitle: const Text('Nhắc hẹn, hạn công việc và đếm ngược'),
                  value: enabled,
                  onChanged: (v) =>
                      ref.read(notificationsEnabledProvider.notifier).set(v),
                ),
                if (perms != null && !perms.notifications)
                  ListTile(
                    leading: const Icon(Icons.notifications_off_outlined),
                    title: const Text('Chưa được cấp quyền thông báo'),
                    subtitle: const Text('Nhấn để cấp quyền'),
                    onTap: () =>
                        request(platform.requestNotificationPermission),
                  ),
                if (perms != null && perms.notifications && !perms.exactAlarms)
                  ListTile(
                    leading: const Icon(Icons.alarm_off_outlined),
                    title: const Text('Chưa cho phép báo thức chính xác'),
                    subtitle: const Text(
                      'Thông báo có thể trễ vài phút. Nhấn để cấp quyền',
                    ),
                    onTap: () => request(platform.requestExactAlarmPermission),
                  ),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Gửi thông báo thử'),
                  onTap: () async {
                    try {
                      await platform.showTest();
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Không gửi được thông báo thử'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
