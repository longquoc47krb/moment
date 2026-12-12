import 'package:flutter/material.dart';

import '../../core/event_theme/event_background.dart';
import '../../core/event_theme/event_theme_providers.dart';
import '../../core/format.dart';
import '../../domain/event_theme/event_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/emoji.dart';
import '../../core/widgets_sync/widget_catalog.dart';
import '../../domain/entities/entities.dart';
import '../../domain/holidays.dart';
import '../../domain/lunar/lunar_calendar.dart';
import '../../domain/queries.dart';

// Colours copied from android/app/src/main/res/values/colors.xml so the
// previews match the real widgets.
// Widgets are fully transparent with light text and a soft shadow, whatever
// the app theme. The previews paint a stand-in wallpaper behind them, because
// the real one belongs to the user's launcher.
const Color _card = Color(0x14FFFFFF);
const Color _text = Color(0xFFFFFFFF);
const Color _text2 = Color(0xCCFFFFFF);
const Color _primary = Color(0xFFFDC52C);
const Color _danger = Color(0xFFFFA3AB);
const _textShadow = [
  Shadow(color: Color(0x80000000), blurRadius: 6, offset: Offset(0, 1.5)),
];
const _wallpaper = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF071B4A), Color(0xFF1657B8), Color(0xFFA50044)],
);

const _white70 = Color(0xB3FFFFFF);
const _gradient = LinearGradient(
  begin: Alignment.topRight,
  end: Alignment.bottomLeft,
  colors: [Color(0xFF1657B8), Color(0xFF6A2A9A), Color(0xFFA50044)],
);

/// What the previews show: the user's own data, never invented samples.
class WidgetPreviewData {
  const WidgetPreviewData({
    required this.now,
    this.countdown,
    this.openTasks = const [],
    this.doneToday = 0,
    this.reminder,
    this.countdownTheme,
  });

  final DateTime now;

  /// Event theme of [countdown], drawn behind the countdown widgets.
  final EventTheme? countdownTheme;
  final Countdown? countdown;
  final List<Task> openTasks;
  final int doneToday;
  final Reminder? reminder;

  factory WidgetPreviewData.from({
    required DateTime now,
    required List<Countdown> countdowns,
    required List<TaskWithSubtasks> tasks,
    required List<Reminder> reminders,
    String defaultTheme = themeAuto,
  }) {
    final today = dateOnly(now);
    final cds =
        countdowns
            .where((c) => !c.isArchived && !c.targetAt.isBefore(today))
            .toList()
          ..sort((a, b) {
            if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
            return a.targetAt.compareTo(b.targetAt);
          });
    final open =
        tasks
            .map((t) => t.task)
            .where((t) => !t.isCompleted && !t.isArchived)
            .toList()
          ..sort((a, b) {
            if (a.dueAt == null && b.dueAt == null) return 0;
            if (a.dueAt == null) return 1;
            if (b.dueAt == null) return -1;
            return a.dueAt!.compareTo(b.dueAt!);
          });
    final done = tasks
        .map((t) => t.task)
        .where(
          (t) =>
              t.isCompleted &&
              !t.isArchived &&
              t.completedAt != null &&
              dateOnly(t.completedAt!) == today,
        )
        .length;
    final next =
        reminders
            .where((r) => !r.isCompleted && !r.remindAt.isBefore(now))
            .toList()
          ..sort((a, b) => a.remindAt.compareTo(b.remindAt));
    return WidgetPreviewData(
      now: now,
      countdown: cds.firstOrNull,
      openTasks: open,
      doneToday: done,
      reminder: next.firstOrNull,
      countdownTheme: cds.isEmpty
          ? null
          : themeForCountdown(cds.first, defaultTheme),
    );
  }
}

/// Size of one launcher cell used for the previews, in logical pixels.
const _cell = 84.0;

/// A Flutter drawing of a shipped Android widget, in its real size and colours.
/// It mirrors the native layout; the real thing is rendered by RemoteViews.
class WidgetPreview extends StatelessWidget {
  const WidgetPreview({super.key, required this.spec, required this.data});
  final WidgetSpec spec;
  final WidgetPreviewData data;

  static Size sizeOf(WidgetSpec s) {
    final p = s.size.split('x');
    return Size(int.parse(p[0]) * _cell, int.parse(p[1]) * _cell);
  }

  @override
  Widget build(BuildContext context) {
    final size = sizeOf(spec);
    final body = switch (spec.androidName) {
      'CountdownSmallWidget' => _CountdownBody(data: data, wide: false),
      'CountdownWideWidget' => _CountdownBody(data: data, wide: true),
      'TodoSmallWidget' => _TodoSmall(data: data),
      'TodoMediumWidget' => _TodoMedium(data: data),
      'TodoLargeWidget' => _TodoLarge(data: data),
      'ReminderWidget' => _ReminderBody(data: data),
      'AllInOneWidget' => _AllInOne(data: data),
      'QuickAddWidget' => const _QuickAdd(),
      'LunarSmallWidget' => _LunarSmall(now: data.now),
      'LunarMediumWidget' => _LunarMedium(now: data.now),
      'LunarLargeWidget' => _LunarLarge(now: data.now),
      _ => const SizedBox.shrink(),
    };
    final gradient = spec.androidName.startsWith('Countdown');
    final themed = gradient && data.countdownTheme != null;
    final card = Container(
      width: size.width,
      height: size.height,
      padding: EdgeInsets.all(spec.androidName == 'QuickAddWidget' ? 8 : 14),
      decoration: BoxDecoration(
        gradient: gradient ? (themed ? null : _gradient) : _wallpaper,
        borderRadius: BorderRadius.circular(24),
      ),
      child: DefaultTextStyle(
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          color: _text,
          fontSize: 13,
          shadows: _textShadow,
        ),
        child: body,
      ),
    );
    return Semantics(
      label: 'Xem trước widget ${spec.title}',
      child: themed
          ? SizedBox(
              width: size.width,
              height: size.height,
              child: EventBackground(
                theme: data.countdownTheme,
                phase: phaseFor(data.countdown!.targetAt, data.now),
                profile: MotionProfile.still,
                radius: BorderRadius.circular(24),
                child: card,
              ),
            )
          : card,
    );
  }
}

TextStyle _s(double size, {Color? color, bool bold = false}) => TextStyle(
  fontSize: size,
  color: color ?? _text,
  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
  height: 1.15,
  shadows: _textShadow,
);

Widget _empty(String text, {Color? color}) => Center(
  child: Text(
    text,
    textAlign: TextAlign.center,
    style: _s(14, color: color ?? _text2),
  ),
);

class _CountdownBody extends StatelessWidget {
  const _CountdownBody({required this.data, required this.wide});
  final WidgetPreviewData data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final c = data.countdown;
    if (c == null) return _empty('Chưa có đếm ngược', color: _white70);
    final days = dateOnly(c.targetAt).difference(dateOnly(data.now)).inDays;
    if (!wide) {
      final big = days == 0 ? 'HÔM NAY' : (days < 0 ? 'ĐÃ DIỄN RA' : '$days');
      return Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  big,
                  maxLines: 1,
                  style:
                      _s(
                        days > 0 ? 110 : 30,
                        color: Colors.white,
                        bold: true,
                      ).copyWith(
                        fontWeight: FontWeight.w900,
                        fontFamily: AppTheme.displayFamily,
                      ),
                ),
              ),
            ),
          ),
          if (days != 0)
            Text(
              days > 0 ? 'NGÀY CÒN LẠI' : '${-days} NGÀY TRƯỚC',
              style: _s(
                11,
                color: _white70,
                bold: true,
              ).copyWith(letterSpacing: 1.2),
            ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${c.title} · ${formatDate(c.targetAt)}',
              maxLines: 1,
              style: _s(12, color: Colors.white, bold: true),
            ),
          ),
        ],
      );
    }
    final big = days == 0 ? 'HÔM NAY' : (days < 0 ? 'ĐÃ DIỄN RA' : '$days');
    return Row(
      children: [
        Expanded(
          flex: 38,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      big,
                      maxLines: 1,
                      style:
                          _s(
                            days > 0 ? 96 : 26,
                            color: Colors.white,
                            bold: true,
                          ).copyWith(
                            fontWeight: FontWeight.w900,
                            fontFamily: AppTheme.displayFamily,
                          ),
                    ),
                  ),
                ),
              ),
              if (days != 0)
                Text(
                  days > 0 ? 'NGÀY CÒN LẠI' : '${-days} NGÀY TRƯỚC',
                  style: _s(
                    10,
                    color: _white70,
                    bold: true,
                  ).copyWith(letterSpacing: 1),
                ),
            ],
          ),
        ),
        Expanded(
          flex: 40,
          child: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _s(18, color: Colors.white, bold: true),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_weekdayVi(c.targetAt)}, ${formatDate(c.targetAt)}',
                  maxLines: 2,
                  style: _s(12, color: _white70),
                ),
              ],
            ),
          ),
        ),
        const Spacer(flex: 22),
      ],
    );
  }
}

String _weekdayVi(DateTime d) => const [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ nhật',
][d.weekday - 1];

Widget _taskRow(Task t, DateTime now) {
  final overdue = t.dueAt != null && t.dueAt!.isBefore(now);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(Icons.radio_button_unchecked_rounded, size: 20, color: _primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            t.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _s(15),
          ),
        ),
        if (t.dueAt != null)
          Text(
            t.hasDueTime
                ? '${formatDate(t.dueAt!)} ${formatTime(t.dueAt!)}'
                : formatDate(t.dueAt!),
            style: _s(13, color: overdue ? _danger : _text2),
          ),
      ],
    ),
  );
}

class _TodoSmall extends StatelessWidget {
  const _TodoSmall({required this.data});
  final WidgetPreviewData data;

  @override
  Widget build(BuildContext context) {
    final open = data.openTasks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Công việc', style: _s(14, color: _text2)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${open.length}',
              style: _s(
                54,
                color: _primary,
                bold: true,
              ).copyWith(fontFamily: AppTheme.displayFamily),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'chưa xong',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _s(14, color: _text2),
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: Text(
                open.isEmpty ? 'Không có việc nào' : open.first.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _s(15),
              ),
            ),
            if (open.isNotEmpty)
              Icon(
                Icons.radio_button_unchecked_rounded,
                size: 28,
                color: _primary,
              ),
          ],
        ),
      ],
    );
  }
}

class _TodoMedium extends StatelessWidget {
  const _TodoMedium({required this.data});
  final WidgetPreviewData data;

  @override
  Widget build(BuildContext context) {
    final open = data.openTasks;
    final total = open.length + data.doneToday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Việc hôm nay', style: _s(15, bold: true))),
            Text(
              '${data.doneToday}/$total',
              style: _s(13, color: _primary, bold: true),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (open.isEmpty)
          Expanded(child: _empty('Không có việc hôm nay'))
        else
          for (final t in open.take(2)) _taskRow(t, data.now),
      ],
    );
  }
}

class _TodoLarge extends StatelessWidget {
  const _TodoLarge({required this.data});
  final WidgetPreviewData data;

  @override
  Widget build(BuildContext context) {
    final open = data.openTasks;
    final total = open.length + data.doneToday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Công việc', style: _s(18, bold: true))),
            Text(
              '${data.doneToday}/$total',
              style: _s(15, color: _primary, bold: true),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : data.doneToday / total,
            minHeight: 6,
            color: _primary,
            backgroundColor: _card,
          ),
        ),
        const SizedBox(height: 6),
        if (open.isEmpty)
          Expanded(child: _empty('Không có việc nào'))
        else
          for (final t in open.take(7)) _taskRow(t, data.now),
      ],
    );
  }
}

class _ReminderBody extends StatelessWidget {
  const _ReminderBody({required this.data});
  final WidgetPreviewData data;

  @override
  Widget build(BuildContext context) {
    final r = data.reminder;
    if (r == null) return _empty('Không có cuộc hẹn sắp tới');
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: _card, shape: BoxShape.circle),
          child: const Center(child: EmojiIcon(Emoji.bell, size: 30)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nhắc hẹn kế tiếp', style: _s(13, color: _text2)),
              Text(
                r.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _s(18, bold: true),
              ),
              Text(
                '${formatTime(r.remindAt)} · ${formatDate(r.remindAt)}'
                '${r.location != null && r.location!.isNotEmpty ? ' · ${r.location}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _s(14, color: _primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AllInOne extends StatelessWidget {
  const _AllInOne({required this.data});
  final WidgetPreviewData data;

  @override
  Widget build(BuildContext context) {
    final c = data.countdown;
    final days = c == null
        ? null
        : dateOnly(c.targetAt).difference(dateOnly(data.now)).inDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: _gradient,
            borderRadius: BorderRadius.circular(18),
          ),
          child: c == null
              ? Text('Chưa có đếm ngược', style: _s(15, color: _white70))
              : Row(
                  children: [
                    EmojiIcon(emojiAt(c.iconIndex), size: 28),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        c.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _s(16, color: Colors.white, bold: true),
                      ),
                    ),
                    Text(
                      days == 0 ? 'Hôm nay' : '$days ngày',
                      style: _s(20, color: Colors.white, bold: true),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        Text('Việc hôm nay', style: _s(14, color: _text2)),
        if (data.openTasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Không có việc nào', style: _s(15)),
          )
        else
          for (final t in data.openTasks.take(4)) _taskRow(t, data.now),
        const Spacer(),
        if (data.reminder != null)
          Row(
            children: [
              const EmojiIcon(Emoji.bell, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${data.reminder!.title} · ${formatTime(data.reminder!.remindAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _s(15),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _QuickAdd extends StatelessWidget {
  const _QuickAdd();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget icon, String label) => Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(height: 2),
          Text(label, style: _s(13)),
        ],
      ),
    );
    return Row(
      children: [
        item(Icon(Icons.task_alt_rounded, size: 26, color: _primary), 'Việc'),
        item(const EmojiIcon(Emoji.bell, size: 26), 'Hẹn'),
        item(const EmojiIcon(Emoji.hourglass, size: 26), 'Đếm'),
      ],
    );
  }
}

class _LunarSmall extends StatelessWidget {
  const _LunarSmall({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = LunarCalendar.solarToLunar(now);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(LunarCalendar.weekdayName(now), style: _s(14, color: _text2)),
        Text(
          '${now.day}',
          style: _s(
            64,
            color: _primary,
            bold: true,
          ).copyWith(fontFamily: AppTheme.displayFamily),
        ),
        Text(lunarShort(l), style: _s(17, bold: true)),
        Text(LunarCalendar.yearCanChi(l.year), style: _s(13, color: _text2)),
      ],
    );
  }
}

class _LunarMedium extends StatelessWidget {
  const _LunarMedium({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = LunarCalendar.solarToLunar(now);
    final holiday = holidaysOn(now).firstOrNull;
    return Row(
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(LunarCalendar.weekdayName(now), style: _s(14, color: _text2)),
            Text(
              '${now.day}',
              style: _s(
                72,
                color: _primary,
                bold: true,
              ).copyWith(fontFamily: AppTheme.displayFamily),
            ),
            Text(
              'Tháng ${now.month}/${now.year}',
              style: _s(13, color: _text2),
            ),
          ],
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Âm lịch ${lunarShort(l)}', style: _s(19, bold: true)),
              Text(
                'Ngày ${LunarCalendar.dayCanChi(now)}',
                style: _s(14, color: _text2),
              ),
              Text(
                'Năm ${LunarCalendar.yearCanChi(l.year)}',
                style: _s(14, color: _text2),
              ),
              if (holiday != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    holiday.name,
                    style: _s(14, color: _danger, bold: true),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LunarLarge extends StatelessWidget {
  const _LunarLarge({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(now.year, now.month);
    final days = DateUtils.getDaysInMonth(now.year, now.month);
    final lead = first.weekday - 1; // Monday first
    final rows = ((lead + days) / 7).ceil();
    return Column(
      children: [
        Text('Tháng ${now.month}, ${now.year}', style: _s(17, bold: true)),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    weekdayShort(i),
                    style: _s(12, color: i >= 6 ? _danger : _text2),
                  ),
                ),
              ),
          ],
        ),
        for (var r = 0; r < rows; r++)
          Expanded(
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(child: _day(r * 7 + c - lead + 1, days)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _day(int d, int days) {
    if (d < 1 || d > days) return const SizedBox.shrink();
    final date = DateTime(now.year, now.month, d);
    final l = LunarCalendar.solarToLunar(date);
    final today = d == now.day;
    final special = l.day == 1 || l.day == 15 || holidaysOn(date).isNotEmpty;
    return Container(
      margin: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: today ? _primary : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$d',
            style: _s(14, bold: true, color: today ? Colors.white : _text),
          ),
          Text(
            l.day == 1 ? lunarShort(l) : '${l.day}',
            style: _s(
              8,
              color: today
                  ? _white70
                  : special
                  ? _danger
                  : _text2,
            ),
          ),
        ],
      ),
    );
  }
}
