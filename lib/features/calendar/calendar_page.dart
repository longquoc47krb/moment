import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/clock.dart';
import '../../core/format.dart';
import '../../core/settings/settings_providers.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/emoji.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/glass.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';
import '../../domain/queries.dart';
import 'calendar_search_sheet.dart';
import 'personal_event_sheet.dart';

enum CalendarView { month, week, day }

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  CalendarView _view = CalendarView.month;
  late DateTime _selected;
  bool _lunarPrimary = false;

  @override
  void initState() {
    super.initState();
    _selected = dateOnly(ref.read(clockProvider)());
    // Let the shell's quick-add button create items on the selected day.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        ref.read(calendarSelectedDayProvider.notifier).set(_selected);
    });
  }

  void _select(DateTime d) {
    setState(() => _selected = dateOnly(d));
    ref.read(calendarSelectedDayProvider.notifier).set(_selected);
  }

  void _shift(int dir) {
    switch (_view) {
      case CalendarView.month:
        _select(DateTime(_selected.year, _selected.month + dir, 1));
      case CalendarView.week:
        _select(_selected.add(Duration(days: 7 * dir)));
      case CalendarView.day:
        _select(_selected.add(Duration(days: dir)));
    }
  }

  Future<void> _jump() async {
    final d = await pickDate(
      context,
      initial: _selected,
      first: DateTime(1950),
      last: DateTime(2100),
    );
    if (d != null) _select(d);
  }

  Future<void> _search() async {
    final d = await showCalendarSearch(
      context,
      year: _selected.year,
      official: ref.read(officialHolidaysProvider),
      traditional: ref.read(traditionalHolidaysProvider),
    );
    if (d != null) _select(d);
  }

  String get _title {
    switch (_view) {
      case CalendarView.month:
        return monthYear(_selected);
      case CalendarView.week:
        final s = _weekStart(_selected);
        final e = s.add(const Duration(days: 6));
        return '${s.day}/${s.month} – ${e.day}/${e.month}/${e.year}';
      case CalendarView.day:
        return formatDate(_selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = dateOnly(ref.watch(clockProvider)());
    final tasks = ref.watch(tasksProvider).value ?? const [];
    final reminders = ref.watch(remindersProvider).value ?? const [];
    final countdowns = ref.watch(countdownsProvider).value ?? const [];
    final events = ref.watch(calendarEventsProvider).value ?? const [];
    final official = ref.watch(officialHolidaysProvider);
    final traditional = ref.watch(traditionalHolidaysProvider);

    DayItems itemsFor(DateTime d) => itemsOnDay(
      d,
      tasks: tasks,
      reminders: reminders,
      countdowns: countdowns,
      events: events,
      officialHolidays: official,
      traditionalHolidays: traditional,
    );

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MomentDims.screenPadding,
              MomentDims.sm,
              MomentDims.sm,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('Lịch', style: theme.textTheme.headlineMedium),
                ),
                IconButton(
                  tooltip: _lunarPrimary
                      ? 'Hiển thị ngày dương lớn'
                      : 'Hiển thị ngày âm lớn',
                  icon: Icon(
                    _lunarPrimary
                        ? Icons.nightlight_round
                        : Icons.wb_sunny_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _lunarPrimary = !_lunarPrimary),
                ),
                IconButton(
                  tooltip: 'Tìm ngày lễ, ngày âm',
                  icon: const Icon(Icons.search_rounded),
                  onPressed: _search,
                ),
                IconButton(
                  tooltip: 'Thêm sự kiện lịch',
                  icon: const Icon(Icons.event_note_rounded),
                  onPressed: () =>
                      showPersonalEventSheet(context, date: _selected),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MomentDims.screenPadding,
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Trước',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: _jump,
                    child: Text(
                      _title,
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Sau',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => _shift(1),
                ),
                TextButton(
                  onPressed: () => _select(today),
                  child: const Text('Hôm nay'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MomentDims.screenPadding,
              vertical: MomentDims.xs,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<CalendarView>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: CalendarView.month,
                    label: Text('Tháng'),
                  ),
                  ButtonSegment(value: CalendarView.week, label: Text('Tuần')),
                  ButtonSegment(value: CalendarView.day, label: Text('Ngày')),
                ],
                selected: {_view},
                onSelectionChanged: (s) => setState(() => _view = s.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_view) {
              CalendarView.month => _MonthView(
                selected: _selected,
                today: today,
                lunarPrimary: _lunarPrimary,
                itemsFor: itemsFor,
                onSelect: _select,
              ),
              CalendarView.week => _WeekView(
                selected: _selected,
                today: today,
                lunarPrimary: _lunarPrimary,
                itemsFor: itemsFor,
                onSelect: _select,
              ),
              CalendarView.day => ListView(
                padding: _listPadding,
                children: [
                  DayDetail(day: _selected, items: itemsFor(_selected)),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

const _listPadding = EdgeInsets.fromLTRB(
  MomentDims.screenPadding,
  MomentDims.sm,
  MomentDims.screenPadding,
  120,
);

DateTime _weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - 1));

// ---------------------------------------------------------------- Month --

class _MonthView extends StatelessWidget {
  const _MonthView({
    required this.selected,
    required this.today,
    required this.lunarPrimary,
    required this.itemsFor,
    required this.onSelect,
  });

  final DateTime selected;
  final DateTime today;
  final bool lunarPrimary;
  final DayItems Function(DateTime) itemsFor;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final first = DateTime(selected.year, selected.month, 1);
    final daysIn = DateTime(selected.year, selected.month + 1, 0).day;
    final lead = first.weekday - 1;
    final rows = ((lead + daysIn) / 7).ceil();
    final start = DateTime(first.year, first.month, 1 - lead);

    return ListView(
      padding: _listPadding,
      children: [
        Row(
          children: [
            for (var w = 1; w <= 7; w++)
              Expanded(
                child: Center(
                  child: Text(
                    weekdayShort(w),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: w == 7 ? MomentColors.danger : p.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: MomentDims.xs),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final d = DateTime(
                        start.year,
                        start.month,
                        start.day + r * 7 + c,
                      );
                      return _DayCell(
                        day: d,
                        inMonth: d.month == selected.month,
                        isToday: sameDay(d, today),
                        isSelected: sameDay(d, selected),
                        lunarPrimary: lunarPrimary,
                        items: itemsFor(d),
                        onTap: () => onSelect(d),
                      );
                    },
                  ),
                ),
            ],
          ),
        const SizedBox(height: MomentDims.md),
        DayDetail(day: selected, items: itemsFor(selected)),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.lunarPrimary,
    required this.items,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool lunarPrimary;
  final DayItems items;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final lunar = LunarCalendar.solarToLunar(day);
    final isHoliday = items.holidays.isNotEmpty;
    final special = lunar.day == 1 || lunar.day == 15;
    final dim = inMonth ? 1.0 : 0.35;

    final solarText = '${day.day}';
    final lunarText = lunar.day == 1
        ? '1/${lunar.month}${lunar.isLeapMonth ? 'N' : ''}'
        : '${lunar.day}';

    final bigText = lunarPrimary ? lunarText : solarText;
    final smallText = lunarPrimary ? solarText : lunarText;

    Color bigColor = day.weekday == DateTime.sunday || isHoliday
        ? MomentColors.danger
        : p.textPrimary;
    if (isSelected) bigColor = Colors.white;

    final dots = <Color>[
      if (isHoliday) MomentColors.holiday,
      if (items.events.isNotEmpty) MomentColors.personalEvent,
      if (items.tasks.isNotEmpty) MomentColors.task,
      if (items.reminders.isNotEmpty || items.countdowns.isNotEmpty)
        MomentColors.primary,
    ];

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${formatLongDate(day)}, âm lịch ${lunarShort(lunar)}${isHoliday ? ', ${items.holidays.first.name}' : ''}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: dim,
          child: Center(
            child: Container(
              width: 58,
              height: 58,
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: isSelected ? MomentColors.garnet : null,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: MomentColors.pink.withValues(alpha: 0.45),
                          blurRadius: 14,
                        ),
                      ]
                    : null,
                shape: BoxShape.circle,
                border: isToday && !isSelected
                    ? Border.all(color: MomentColors.primary, width: 1.6)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    bigText,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: bigColor,
                    ),
                  ),
                  Text(
                    smallText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: special ? FontWeight.w700 : FontWeight.w400,
                      color: isSelected
                          ? Colors.white70
                          : special
                          ? MomentColors.holiday
                          : p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 5,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final c in dots.take(3))
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.white : c,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- Week --

class _WeekView extends StatelessWidget {
  const _WeekView({
    required this.selected,
    required this.today,
    required this.lunarPrimary,
    required this.itemsFor,
    required this.onSelect,
  });

  final DateTime selected;
  final DateTime today;
  final bool lunarPrimary;
  final DayItems Function(DateTime) itemsFor;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final start = _weekStart(selected);
    final p = context.palette;
    final theme = Theme.of(context);
    return ListView(
      padding: _listPadding,
      children: [
        for (var i = 0; i < 7; i++)
          Builder(
            builder: (_) {
              final d = DateTime(start.year, start.month, start.day + i);
              final items = itemsFor(d);
              final lunar = LunarCalendar.solarToLunar(d);
              final isSel = sameDay(d, selected);
              final isToday = sameDay(d, today);
              return Padding(
                padding: const EdgeInsets.only(bottom: MomentDims.sm),
                child: GlassCard(
                  radius: MomentDims.cardRadius - 6,
                  onTap: () => onSelect(d),
                  color: isSel
                      ? MomentColors.primary.withValues(alpha: 0.12)
                      : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 56,
                        child: Column(
                          children: [
                            Text(
                              weekdayShort(d.weekday),
                              style: TextStyle(
                                fontSize: 12,
                                color: d.weekday == 7
                                    ? MomentColors.danger
                                    : p.textSecondary,
                              ),
                            ),
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: isToday
                                    ? Border.all(
                                        color: MomentColors.primary,
                                        width: 1.6,
                                      )
                                    : null,
                              ),
                              child: Text(
                                lunarPrimary ? '${lunar.day}' : '${d.day}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              lunarPrimary
                                  ? '${d.day}/${d.month}'
                                  : lunarShort(lunar),
                              style: TextStyle(
                                fontSize: 10,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: items.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  top: MomentDims.sm,
                                ),
                                child: Text(
                                  'Không có gì',
                                  style: theme.textTheme.bodySmall,
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final h in items.holidays)
                                    _Line(
                                      const EmojiIcon(Emoji.flag, size: 18),
                                      h.name,
                                      h.official
                                          ? MomentColors.holiday
                                          : MomentColors.personalEvent,
                                    ),
                                  for (final e in items.events)
                                    _Line(
                                      const EmojiIcon(
                                        Emoji.birthdayCake,
                                        size: 18,
                                      ),
                                      e.title,
                                      MomentColors.personalEvent,
                                    ),
                                  for (final c in items.countdowns)
                                    _Line(
                                      const EmojiIcon(
                                        Emoji.hourglass,
                                        size: 18,
                                      ),
                                      c.title,
                                      MomentColors.primary,
                                    ),
                                  for (final r in items.reminders)
                                    _Line(
                                      const EmojiIcon(Emoji.bell, size: 18),
                                      '${formatTime(r.remindAt)} ${r.title}',
                                      MomentColors.primary,
                                    ),
                                  for (final t in items.tasks)
                                    _Line(
                                      Icon(
                                        t.task.isCompleted
                                            ? Icons.check_circle_rounded
                                            : Icons
                                                  .radio_button_unchecked_rounded,
                                        size: 16,
                                        color: MomentColors.task,
                                      ),
                                      t.task.title,
                                      MomentColors.task,
                                    ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, this.color);
  final Widget icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        icon,
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );
}

// --------------------------------------------------------- Day details --

/// Full solar + lunar information and everything scheduled on [day].
class DayDetail extends ConsumerWidget {
  const DayDetail({super.key, required this.day, required this.items});
  final DateTime day;
  final DayItems items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = context.palette;
    final lunar = LunarCalendar.solarToLunar(day);
    final term = LunarCalendar.solarTermStartingOn(day);
    final dateParam = day.toIso8601String();

    Widget section(String title, List<Widget> children) => children.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  top: MomentDims.md,
                  bottom: MomentDims.xs,
                ),
                child: Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ...children,
            ],
          );

    Widget tile(
      Widget icon,
      Color color,
      String title,
      String? subtitle,
      VoidCallback onTap,
    ) => ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: color.withValues(alpha: 0.15),
        child: icon,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: onTap,
    );

    return GlassCard(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formatLongDate(day), style: theme.textTheme.titleLarge),
            const SizedBox(height: 2),
            Text(
              'Âm lịch: ${lunarLong(lunar)}',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: MomentColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Ngày ${LunarCalendar.dayCanChi(day)} · '
              'tháng ${LunarCalendar.monthCanChi(lunar)} · '
              'năm ${LunarCalendar.yearCanChi(lunar.year)}',
              style: theme.textTheme.bodySmall,
            ),
            if (term != null ||
                lunar.day == 1 ||
                lunar.day == 15 ||
                items.holidays.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: MomentDims.sm),
                child: Wrap(
                  spacing: MomentDims.sm,
                  runSpacing: MomentDims.xs,
                  children: [
                    if (lunar.day == 1)
                      const _Tag('Mùng 1', MomentColors.holiday),
                    if (lunar.day == 15)
                      const _Tag('Ngày rằm', MomentColors.holiday),
                    if (term != null) _Tag('Tiết $term', MomentColors.mint),
                    for (final h in items.holidays)
                      _Tag(
                        h.name,
                        h.official
                            ? MomentColors.holiday
                            : MomentColors.personalEvent,
                      ),
                  ],
                ),
              ),
            section('Sự kiện', [
              for (final h in items.holidays)
                tile(
                  const EmojiIcon(Emoji.flag, size: 22),
                  h.official
                      ? MomentColors.holiday
                      : MomentColors.personalEvent,
                  h.name,
                  h.official ? 'Ngày lễ' : 'Ngày truyền thống',
                  () {},
                ),
              for (final e in items.events)
                tile(
                  EmojiIcon(
                    e.kind == CalendarEventKind.anniversary
                        ? Emoji.candle
                        : Emoji.birthdayCake,
                    size: 22,
                  ),
                  MomentColors.personalEvent,
                  e.title,
                  e.isLunar ? 'Âm lịch' : null,
                  () => showPersonalEventSheet(context, event: e, date: day),
                ),
              for (final c in items.countdowns)
                tile(
                  const EmojiIcon(Emoji.hourglass, size: 22),
                  MomentColors.primary,
                  c.title,
                  'Đếm ngược',
                  () => context.push('/countdown/${c.id}'),
                ),
            ]),
            section('Nhắc hẹn', [
              for (final r in items.reminders)
                tile(
                  const EmojiIcon(Emoji.bell, size: 22),
                  MomentColors.primary,
                  r.title,
                  formatTime(r.remindAt),
                  () => context.push('/reminders/${r.id}/edit'),
                ),
            ]),
            section('Công việc', [
              for (final t in items.tasks)
                tile(
                  Icon(
                    t.task.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: MomentColors.task,
                  ),
                  MomentColors.task,
                  t.task.title,
                  null,
                  () => context.push('/tasks/${t.task.id}'),
                ),
            ]),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: MomentDims.md),
                child: Text(
                  'Không có sự kiện nào trong ngày này.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: MomentDims.md),
            Wrap(
              spacing: MomentDims.sm,
              runSpacing: MomentDims.sm,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.add_task_rounded, size: 18),
                  label: const Text('Công việc'),
                  side: BorderSide.none,
                  onPressed: () => context.push('/tasks/new?date=$dateParam'),
                ),
                ActionChip(
                  avatar: const Icon(
                    Icons.notifications_none_rounded,
                    size: 18,
                  ),
                  label: const Text('Nhắc hẹn'),
                  side: BorderSide.none,
                  onPressed: () =>
                      context.push('/reminders/new?date=$dateParam'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.timer_outlined, size: 18),
                  label: const Text('Đếm ngược'),
                  side: BorderSide.none,
                  onPressed: () =>
                      context.push('/countdown/new?date=$dateParam'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.event_note_rounded, size: 18),
                  label: const Text('Sự kiện lịch'),
                  side: BorderSide.none,
                  onPressed: () => showPersonalEventSheet(context, date: day),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

/// Day currently selected on the calendar tab; the quick-add sheet uses it.
class CalendarSelectedDay extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;
  void set(DateTime d) => state = d;
}

final calendarSelectedDayProvider =
    NotifierProvider<CalendarSelectedDay, DateTime?>(CalendarSelectedDay.new);
