import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/notifications/notification_sync.dart';
import 'package:moment/core/settings/settings_providers.dart';
import 'package:moment/data/providers.dart';
import 'package:moment/domain/entities/entities.dart';

import 'helpers.dart';

Reminder _reminder(DateTime at, {List<int> advance = const []}) => Reminder(
  id: 0,
  title: 'Họp nhóm',
  description: '',
  remindAt: at,
  repeat: RepeatRule.none,
  advanceMinutes: advance,
  isCompleted: false,
  leapPolicy: LeapMonthPolicy.regularOnly,
  missingDayPolicy: MissingDayPolicy.lastDayOfMonth,
  createdAt: testNow,
);

void main() {
  testWidgets('saving, completing and disabling keep schedule in sync', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await settle(tester);
    final fake = app.container.read(
      notificationPlatformProvider,
    ) as FakeNotificationPlatform;
    final repo = app.container.read(reminderRepositoryProvider);

    final id = await repo.save(
      _reminder(DateTime(2026, 12, 12, 14), advance: [30]),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fake.plan.map((n) => n.when).toList(), [
      DateTime(2026, 12, 12, 13, 30),
      DateTime(2026, 12, 12, 14),
    ]);

    await repo.setCompleted(id, true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fake.plan, isEmpty);

    await repo.setCompleted(id, false);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fake.plan, isNotEmpty);

    await app.container.read(notificationsEnabledProvider.notifier).set(false);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fake.plan, isEmpty);
  });

  testWidgets('deleting an item removes its notifications', (tester) async {
    final app = await pumpApp(tester);
    await settle(tester);
    final fake = app.container.read(
      notificationPlatformProvider,
    ) as FakeNotificationPlatform;
    final repo = app.container.read(reminderRepositoryProvider);
    final id = await repo.save(_reminder(DateTime(2026, 12, 12, 14)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fake.plan, hasLength(1));
    await repo.delete(id);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fake.plan, isEmpty);
  });
}
