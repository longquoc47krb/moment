import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'background_effects.dart';
import '../../core/format.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/theme/presets.dart';
import '../../core/widgets/emoji.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/lunar_picker.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/event_theme/event_theme.dart';
import '../../domain/entities/entities.dart';
import '../../domain/lunar/lunar_calendar.dart';

/// Create (id == null) or edit a countdown.
class CountdownFormPage extends ConsumerWidget {
  const CountdownFormPage({super.key, this.id, this.initialDate});
  final int? id;
  final DateTime? initialDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) return _Form(initial: null, initialDate: initialDate);
    final async = ref.watch(countdownByIdProvider(id!));
    return async.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (e, _) => Scaffold(body: ErrorState(message: '$e')),
      data: (c) => c == null
          ? Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Không tìm thấy sự kiện',
                ),
              ),
            )
          : _Form(initial: c),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.initial, this.initialDate});
  final Countdown? initial;
  final DateTime? initialDate;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late DateTime _date;
  late TimeOfDay _time;
  DateTime? _endDate;
  late bool _isLunar;
  LunarDate? _lunar;
  int? _categoryId;
  late int _icon;
  late int _gradient;
  String? _imagePath;
  late bool _pinned;
  late CountdownDisplayMode _mode;
  int? _remind;
  late BackgroundChoice _bg;
  bool _saving = false;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    _title = TextEditingController(text: c?.title ?? '')
      ..addListener(() {
        if (mounted) setState(() {});
      });
    _desc = TextEditingController(text: c?.description ?? '');
    final base =
        c?.targetAt ??
        (widget.initialDate ?? DateTime.now().add(const Duration(days: 1)));
    _date = DateTime(base.year, base.month, base.day);
    _time = c != null
        ? TimeOfDay(hour: c.targetAt.hour, minute: c.targetAt.minute)
        : const TimeOfDay(hour: 0, minute: 0);
    _endDate = c?.endAt;
    _isLunar = c?.isLunar ?? false;
    if (c != null && c.isLunar && c.lunarDay != null) {
      _lunar = LunarDate(
        day: c.lunarDay!,
        month: c.lunarMonth!,
        year: c.lunarYear!,
        isLeapMonth: c.lunarLeap,
      );
    }
    _categoryId = c?.categoryId;
    _icon = c?.iconIndex ?? 0;
    _gradient = c?.gradientIndex ?? 0;
    _imagePath = c?.imagePath;
    _pinned = c?.isPinned ?? false;
    _mode = c?.displayMode ?? CountdownDisplayMode.largeNumber;
    _remind = c?.remindBeforeMinutes;
    _bg = BackgroundChoice(
      themeId: c?.themeId,
      themeJson: c?.themeJson,
      animationEnabled: c?.animationEnabled,
      intensity: c?.animationIntensity,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await pickDate(context, initial: _date);
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickLunar() async {
    final r = await showLunarDatePicker(context, initialSolar: _date);
    if (r != null) {
      setState(() {
        _lunar = r.lunar;
        _date = r.solar;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final target = Directory(p.join(dir.path, 'countdown_bg'));
      await target.create(recursive: true);
      final dest = p.join(
        target.path,
        '${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
      );
      await File(picked.path).copy(dest);
      setState(() => _imagePath = dest);
    } catch (e) {
      if (mounted) showSnack(context, 'Không thể chọn ảnh: $e');
    }
  }

  Future<void> _customRemind() async {
    final ctrl = TextEditingController();
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nhắc trước (phút)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Ví dụ: 45'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              Navigator.pop(ctx, v != null && v > 0 ? v : null);
            },
            child: const Text('Chọn'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (minutes != null) setState(() => _remind = minutes);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final target = combine(_date, _time);
    if (_endDate != null && _endDate!.isBefore(target)) {
      showSnack(context, 'Thời điểm kết thúc phải sau thời điểm bắt đầu');
      return;
    }
    setState(() => _saving = true);
    final old = widget.initial;
    final lunarNow = _isLunar
        ? (_lunar ?? LunarCalendar.solarToLunar(_date))
        : null;
    final c = Countdown(
      id: old?.id ?? 0,
      title: _title.text.trim(),
      description: _desc.text.trim(),
      targetAt: target,
      endAt: _endDate,
      isLunar: _isLunar,
      lunarDay: lunarNow?.day,
      lunarMonth: lunarNow?.month,
      lunarYear: lunarNow?.year,
      lunarLeap: lunarNow?.isLeapMonth ?? false,
      iconIndex: _icon,
      gradientIndex: _gradient,
      imagePath: _imagePath,
      categoryId: _categoryId,
      isPinned: _pinned,
      isArchived: old?.isArchived ?? false,
      displayMode: _mode,
      remindBeforeMinutes: _remind,
      themeId: _bg.themeId,
      themeJson: _bg.themeJson,
      animationEnabled: _bg.animationEnabled,
      animationIntensity: _bg.intensity,
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    try {
      await ref.read(countdownRepositoryProvider).save(c);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Không thể lưu: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final lunarOfDate = LunarCalendar.solarToLunar(_date);
    final preview = Countdown(
      id: 0,
      title: '',
      description: '',
      targetAt: DateTime.now(),
      isLunar: false,
      lunarLeap: false,
      iconIndex: _icon,
      gradientIndex: _gradient,
      imagePath: _imagePath,
      isPinned: false,
      isArchived: false,
      displayMode: _mode,
      createdAt: DateTime.now(),
    );

    return Form(
      key: _formKey,
      child: FormScaffold(
        title: _editing ? 'Chỉnh sửa đếm ngược' : 'Tạo đếm ngược',
        onSave: _saving ? null : _save,
        children: [
          const FieldLabel('Tên sự kiện *'),
          MomentTextField(
            controller: _title,
            hint: 'Ví dụ: Kỳ nghỉ Tết',
            validator: requiredValidator,
            autofocus: !_editing,
          ),
          const FieldLabel('Mô tả'),
          MomentTextField(
            controller: _desc,
            hint: 'Ghi chú thêm (tùy chọn)',
            maxLines: 3,
          ),
          const FieldLabel('Ngày và giờ'),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Dương lịch')),
              ButtonSegment(value: true, label: Text('Âm lịch')),
            ],
            selected: {_isLunar},
            onSelectionChanged: (s) => setState(() {
              _isLunar = s.first;
              if (_isLunar) _lunar = LunarCalendar.solarToLunar(_date);
            }),
          ),
          const SizedBox(height: MomentDims.sm),
          if (_isLunar)
            PickerTile(
              icon: Icons.nightlight_round,
              value:
                  'Âm lịch: ${lunarLong(_lunar ?? lunarOfDate)}\nDương lịch: ${formatLongDate(_date)}',
              onTap: _pickLunar,
            )
          else
            PickerTile(
              icon: Icons.calendar_today_rounded,
              value:
                  '${formatLongDate(_date)}  ·  ÂL ${lunarShort(lunarOfDate)}',
              onTap: _pickDate,
            ),
          const SizedBox(height: MomentDims.sm),
          PickerTile(
            icon: Icons.schedule_rounded,
            value: '${two(_time.hour)}:${two(_time.minute)}',
            onTap: () async {
              final t = await pickTime(context, _time);
              if (t != null) setState(() => _time = t);
            },
          ),
          const SizedBox(height: MomentDims.sm),
          PickerTile(
            icon: Icons.event_available_rounded,
            value: _endDate == null ? null : formatDateTime(_endDate!),
            placeholder: 'Ngày kết thúc (sự kiện nhiều ngày)',
            onClear: () => setState(() => _endDate = null),
            onTap: () async {
              final d = await pickDate(
                context,
                initial: _endDate ?? _date,
                first: _date,
              );
              if (d == null || !context.mounted) return;
              final t = await pickTime(
                context,
                const TimeOfDay(hour: 23, minute: 59),
              );
              if (t != null) setState(() => _endDate = combine(d, t));
            },
          ),
          const FieldLabel('Danh mục'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              ChoiceChip(
                label: const Text('Không'),
                selected: _categoryId == null,
                side: BorderSide.none,
                onSelected: (_) => setState(() => _categoryId = null),
              ),
              for (final c in categories)
                ChoiceChip(
                  label: Text(c.name),
                  selected: _categoryId == c.id,
                  selectedColor: Color(c.colorValue).withValues(alpha: 0.2),
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _categoryId = c.id),
                ),
            ],
          ),
          const FieldLabel('Biểu tượng'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              for (var i = 0; i < countdownEmojis.length; i++)
                _Swatch(
                  selected: i == _icon,
                  semantic: 'Biểu tượng ${i + 1}',
                  onTap: () => setState(() => _icon = i),
                  child: EmojiIcon(countdownEmojis[i], size: 28),
                ),
            ],
          ),
          // The Aurora theme uses the app gradient: no base colour to choose.
          if (_bg.themeId != themeDefault) ...[
            const FieldLabel('Nền'),
            Wrap(
              spacing: MomentDims.sm,
              runSpacing: MomentDims.sm,
              children: [
                for (var i = 0; i < countdownGradients.length; i++)
                  _Swatch(
                    selected: _imagePath == null && i == _gradient,
                    semantic: 'Màu nền ${i + 1}',
                    onTap: () => setState(() {
                      _gradient = i;
                      _imagePath = null;
                    }),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: countdownGradients[i],
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                _Swatch(
                  selected: _imagePath != null,
                  semantic: 'Chọn ảnh nền',
                  onTap: _pickImage,
                  child: const Icon(Icons.add_photo_alternate_outlined),
                ),
              ],
            ),
          ],
          const SizedBox(height: MomentDims.sm),
          SizedBox(height: 120, child: CountdownPreview(countdown: preview)),
          BackgroundEffectsEditor(
            choice: _bg,
            onChanged: (c) => setState(() => _bg = c),
            title: _title.text,
            colors: [
              for (final c in countdownGradients[_gradient].colors)
                c.toARGB32(),
            ],
            targetAt: combine(_date, _time),
          ),
          const FieldLabel('Kiểu hiển thị'),
          ChoiceChips<CountdownDisplayMode>(
            options: CountdownDisplayMode.values,
            selected: _mode,
            onSelected: (m) => setState(() => _mode = m),
            labelOf: (m) => switch (m) {
              CountdownDisplayMode.largeNumber => 'Số lớn',
              CountdownDisplayMode.circular => 'Vòng tròn',
              CountdownDisplayMode.flipClock => 'Đồng hồ lật',
            },
          ),
          const FieldLabel('Nhắc trước sự kiện'),
          Wrap(
            spacing: MomentDims.sm,
            runSpacing: MomentDims.sm,
            children: [
              ChoiceChip(
                label: const Text('Không'),
                selected: _remind == null,
                side: BorderSide.none,
                onSelected: (_) => setState(() => _remind = null),
              ),
              for (final m in advancePresets)
                ChoiceChip(
                  label: Text(formatMinutes(m)),
                  selected: _remind == m,
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _remind = m),
                ),
              ActionChip(
                label: Text(
                  _remind != null && !advancePresets.contains(_remind)
                      ? formatMinutes(_remind!)
                      : 'Tùy chỉnh',
                ),
                side: BorderSide.none,
                onPressed: _customRemind,
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ghim sự kiện quan trọng'),
            value: _pinned,
            onChanged: (v) => setState(() => _pinned = v),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.selected,
    required this.onTap,
    required this.child,
    required this.semantic,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final String semantic;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: semantic,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.surface,
            border: Border.all(
              color: selected ? MomentColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Small live preview of the chosen background.
class CountdownPreview extends StatelessWidget {
  const CountdownPreview({super.key, required this.countdown});
  final Countdown countdown;

  @override
  Widget build(BuildContext context) {
    return _PreviewBox(countdown: countdown);
  }
}

class _PreviewBox extends StatelessWidget {
  const _PreviewBox({required this.countdown});
  final Countdown countdown;

  @override
  Widget build(BuildContext context) {
    final path = countdown.imagePath;
    final hasImage = path != null && File(path).existsSync();
    return ClipRRect(
      borderRadius: BorderRadius.circular(MomentDims.cardRadius),
      child: Container(
        decoration: hasImage
            ? BoxDecoration(
                image: DecorationImage(
                  image: FileImage(File(path)),
                  fit: BoxFit.cover,
                ),
              )
            : BoxDecoration(gradient: gradientAt(countdown.gradientIndex)),
        alignment: Alignment.center,
        child: EmojiIcon(emojiAt(countdown.iconIndex), size: 64),
      ),
    );
  }
}
