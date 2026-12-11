import 'dart:convert';

import '../entities/entities.dart';
import '../recurrence.dart';

enum NotificationKind { reminder, task, countdown }

/// A single concrete notification to be delivered at [when].
class PlannedNotification {
  const PlannedNotification({
    required this.key,
    required this.kind,
    required this.entityId,
    required this.title,
    required this.body,
    required this.when,
    required this.canComplete,
  });

  /// Stable identity (kind, entity, occurrence, offset). Used to dedupe.
  final String key;
  final NotificationKind kind;
  final int entityId;
  final String title;
  final String body;
  final DateTime when;

  /// Whether the notification offers a "Hoàn thành" action.
  final bool canComplete;

  /// Android notification id derived deterministically from [key]
  /// (FNV-1a, 31 bits) so rescheduling replaces rather than duplicates.
  int get id => stableId(key);

  /// Route opened when the notification is tapped.
  String get route => switch (kind) {
    NotificationKind.reminder => '/reminders/$entityId/edit',
    NotificationKind.task => '/tasks/$entityId',
    NotificationKind.countdown => '/countdown/$entityId',
  };

  /// JSON carried by the notification so taps and action buttons (done,
  /// snooze) work without reading the database first.
  String get payload => jsonEncode({
    'k': kind.name,
    'i': entityId,
    't': title,
    'b': body,
    'c': canComplete,
  });
}

int stableId(String key) {
  var h = 0x811c9dc5;
  for (final c in key.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

/// Hour at which date-only tasks are announced.
const int dateOnlyTaskHour = 9;

/// Android allows ~500 pending alarms per app; stay well under.
const int maxPendingNotifications = 400;

/// How many future occurrences of a repeating reminder are pre-scheduled, so
/// notifications keep firing even if the app is not opened for a while.
const int occurrencesAhead = 6;

String describeOffset(int minutes) {
  if (minutes % 1440 == 0) return '${minutes ~/ 1440} ngày';
  if (minutes % 60 == 0) return '${minutes ~/ 60} giờ';
  return '$minutes phút';
}

/// Pure: turns app data into the exact list of notifications that should be
/// pending at [now]. Deduplicated by key, sorted by time, capped.
List<PlannedNotification> planNotifications({
  required DateTime now,
  required List<Reminder> reminders,
  required List<TaskWithSubtasks> tasks,
  required List<Countdown> countdowns,
}) {
  final byKey = <String, PlannedNotification>{};

  void add(PlannedNotification n) {
    if (!n.when.isAfter(now)) return;
    byKey.putIfAbsent(n.key, () => n);
  }

  for (final r in reminders) {
    if (r.isCompleted) continue;
    final offsets = <int>{0, ...r.advanceMinutes.where((m) => m > 0)};
    var occurrence = r.remindAt;
    var count = 0;
    while (count < occurrencesAhead) {
      for (final off in offsets) {
        final at = occurrence.subtract(Duration(minutes: off));
        final body = off == 0
            ? [
                if (r.location != null && r.location!.isNotEmpty) r.location!,
                if (r.description.isNotEmpty) r.description,
              ].join(' · ')
            : 'Còn ${describeOffset(off)}'
                  '${r.location != null && r.location!.isNotEmpty ? ' · ${r.location}' : ''}';
        add(
          PlannedNotification(
            key: 'reminder:${r.id}:${occurrence.millisecondsSinceEpoch}:$off',
            kind: NotificationKind.reminder,
            entityId: r.id,
            title: r.title,
            body: body,
            when: at,
            canComplete: true,
          ),
        );
      }
      if (r.repeat == RepeatRule.none) break;
      final next = nextOccurrence(
        from: occurrence,
        rule: r.repeat,
        lunarDay: r.lunarDay,
        lunarMonth: r.lunarMonth,
        leapPolicy: r.leapPolicy,
        missingDayPolicy: r.missingDayPolicy,
      );
      if (next == null) break;
      occurrence = next;
      count++;
    }
  }

  for (final t in tasks.map((e) => e.task)) {
    if (t.isCompleted || t.isArchived || t.dueAt == null) continue;
    final due = t.dueAt!;
    final at = t.hasDueTime
        ? due
        : DateTime(due.year, due.month, due.day, dateOnlyTaskHour);
    final stamp = due.millisecondsSinceEpoch;
    add(
      PlannedNotification(
        key: 'task:${t.id}:$stamp:0',
        kind: NotificationKind.task,
        entityId: t.id,
        title: t.title,
        body: t.hasDueTime
            ? 'Đã đến hạn công việc'
            : 'Công việc đến hạn hôm nay',
        when: at,
        canComplete: true,
      ),
    );
    final before = t.remindBeforeMinutes;
    if (before != null && before > 0) {
      add(
        PlannedNotification(
          key: 'task:${t.id}:$stamp:$before',
          kind: NotificationKind.task,
          entityId: t.id,
          title: t.title,
          body: 'Đến hạn sau ${describeOffset(before)}',
          when: at.subtract(Duration(minutes: before)),
          canComplete: true,
        ),
      );
    }
  }

  for (final c in countdowns) {
    if (c.isArchived) continue;
    final stamp = c.targetAt.millisecondsSinceEpoch;
    add(
      PlannedNotification(
        key: 'countdown:${c.id}:$stamp:0',
        kind: NotificationKind.countdown,
        entityId: c.id,
        title: c.title,
        body: 'Đã đến ngày!',
        when: c.targetAt,
        canComplete: false,
      ),
    );
    final before = c.remindBeforeMinutes;
    if (before != null && before > 0) {
      add(
        PlannedNotification(
          key: 'countdown:${c.id}:$stamp:$before',
          kind: NotificationKind.countdown,
          entityId: c.id,
          title: c.title,
          body: 'Còn ${describeOffset(before)}',
          when: c.targetAt.subtract(Duration(minutes: before)),
          canComplete: false,
        ),
      );
    }
  }

  final list = byKey.values.toList()..sort((a, b) => a.when.compareTo(b.when));
  return list.length > maxPendingNotifications
      ? list.sublist(0, maxPendingNotifications)
      : list;
}
