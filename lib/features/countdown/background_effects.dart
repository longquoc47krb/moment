import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/event_theme/event_background.dart';
import '../../core/event_theme/event_theme_providers.dart';
import '../../core/glass/liquid_glass_layer.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/forms.dart';
import '../../domain/event_theme/event_theme.dart';

/// One event's background settings, exactly what is stored on the countdown.
///
/// Mode mapping: AUTO = `themeId == null`, DEFAULT = [themeDefault],
/// CUSTOM = any other theme id.
class BackgroundChoice {
  const BackgroundChoice({
    this.themeId,
    this.themeJson,
    this.animationEnabled,
    this.intensity,
  });

  final String? themeId;
  final String? themeJson;

  /// null follows the app-wide switch.
  final bool? animationEnabled;

  /// `low` / `medium` / `high`, null follows the app-wide level.
  final String? intensity;

  bool get isDefault =>
      themeId == null &&
      themeJson == null &&
      animationEnabled == null &&
      intensity == null;

  BackgroundChoice copyWith({
    String? Function()? themeId,
    String? Function()? themeJson,
    bool? Function()? animationEnabled,
    String? Function()? intensity,
  }) => BackgroundChoice(
    themeId: themeId != null ? themeId() : this.themeId,
    themeJson: themeJson != null ? themeJson() : this.themeJson,
    animationEnabled: animationEnabled != null
        ? animationEnabled()
        : this.animationEnabled,
    intensity: intensity != null ? intensity() : this.intensity,
  );
}

/// "Background & Effects": theme carousel, live preview, animation switch,
/// intensity and reset. Used by the countdown form.
class BackgroundEffectsEditor extends ConsumerStatefulWidget {
  const BackgroundEffectsEditor({
    super.key,
    required this.choice,
    required this.onChanged,
    required this.title,
    required this.colors,
    required this.targetAt,
  });

  final BackgroundChoice choice;
  final ValueChanged<BackgroundChoice> onChanged;

  /// Drives the automatic suggestion.
  final String title;

  /// The event's own gradient, used by Liquid Glass.
  final List<int> colors;
  final DateTime targetAt;

  @override
  ConsumerState<BackgroundEffectsEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<BackgroundEffectsEditor> {
  /// null → the event's real phase.
  CountdownPhase? _previewPhase;

  String get _autoId => detectThemeId(widget.title) ?? themeDefault;

  EventTheme _themeOf(String? id) => resolveTheme(
    themeId: id,
    themeJson: null,
    title: widget.title,
    fallbackColors: widget.colors,
    defaultId: ref.read(defaultThemeProvider),
  );

  @override
  Widget build(BuildContext context) {
    final choice = widget.choice;
    final global = ref.watch(animationsEnabledProvider);
    final level = ref.watch(motionLevelProvider);
    final animated = choice.animationEnabled ?? true;
    final profile = MotionProfile.resolve(
      enabled: global && animated,
      level: motionLevelFromName(choice.intensity) ?? level,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      powerSave: ref.watch(powerSaveProvider),
    );
    final theme = _themeOf(choice.themeId);
    final realPhase = phaseFor(widget.targetAt, DateTime.now());
    final phase = _previewPhase ?? realPhase;
    final suggestion = builtInThemeById(_autoId)?.name ?? 'Liquid Glass';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Background & Effects'),
        SizedBox(
          height: 108,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _ThemeCard(
                key: const ValueKey('theme-auto'),
                label: 'Tự động',
                selected: choice.themeId == null,
                onTap: () => widget.onChanged(
                  choice.copyWith(themeId: () => null, themeJson: () => null),
                ),
                theme: _themeOf(null),
                badge: Icons.auto_awesome_rounded,
              ),
              _ThemeCard(
                key: const ValueKey('theme-$themeDefault'),
                label: 'Liquid Glass',
                selected: choice.themeId == themeDefault,
                onTap: () => widget.onChanged(
                  choice.copyWith(
                    themeId: () => themeDefault,
                    themeJson: () => null,
                  ),
                ),
                theme: liquidGlassTheme(widget.colors),
              ),
              for (final t in builtInThemes)
                _ThemeCard(
                  key: ValueKey('theme-${t.id}'),
                  label: t.name,
                  selected: choice.themeId == t.id,
                  onTap: () => widget.onChanged(
                    choice.copyWith(themeId: () => t.id, themeJson: () => null),
                  ),
                  theme: t,
                ),
            ],
          ),
        ),
        if (choice.themeId == null)
          Padding(
            padding: const EdgeInsets.only(top: MomentDims.sm),
            child: Text(
              'Đề xuất theo tên sự kiện: $suggestion',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: MomentDims.sm),
        SizedBox(
          height: 150,
          child: EventBackground(
            theme: theme,
            phase: phase,
            profile: profile,
            radius: BorderRadius.circular(MomentDims.cardRadius),
            child: Stack(
              children: [
                ThemeGlassPane(theme: theme, radius: MomentDims.cardRadius),
                Padding(
                  padding: const EdgeInsets.all(MomentDims.md),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      theme.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: MomentDims.sm),
        Wrap(
          spacing: MomentDims.sm,
          children: [
            ChoiceChip(
              label: Text('Hiện tại (${_phaseName(realPhase)})'),
              selected: _previewPhase == null,
              side: BorderSide.none,
              onSelected: (_) => setState(() => _previewPhase = null),
            ),
            for (final p in CountdownPhase.values)
              ChoiceChip(
                label: Text(_phaseName(p)),
                selected: _previewPhase == p,
                side: BorderSide.none,
                onSelected: (_) => setState(() => _previewPhase = p),
              ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Hiệu ứng chuyển động'),
          subtitle: Text(
            !global
                ? 'Đang tắt trong Cài đặt'
                : MediaQuery.disableAnimationsOf(context)
                ? 'Hệ thống đang bật giảm chuyển động'
                : 'Tắt để chỉ hiện nền tĩnh',
          ),
          value: animated,
          onChanged: (v) => widget.onChanged(
            choice.copyWith(animationEnabled: () => v ? null : false),
          ),
        ),
        const FieldLabel('Cường độ hiệu ứng'),
        ChoiceChips<String?>(
          options: const [null, 'low', 'medium', 'high'],
          selected: choice.intensity,
          onSelected: (v) =>
              widget.onChanged(choice.copyWith(intensity: () => v)),
          labelOf: (v) => switch (v) {
            'low' => 'Thấp',
            'medium' => 'Vừa',
            'high' => 'Cao',
            _ => 'Theo ứng dụng',
          },
        ),
        const SizedBox(height: MomentDims.sm),
        Text(
          'Nền tự thích ứng chế độ Sáng/Tối của máy.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: choice.isDefault
                ? null
                : () => widget.onChanged(const BackgroundChoice()),
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Đặt lại mặc định'),
          ),
        ),
      ],
    );
  }
}

String _phaseName(CountdownPhase p) => switch (p) {
  CountdownPhase.far => 'Còn xa',
  CountdownPhase.near => 'Sắp tới',
  CountdownPhase.soon => 'Vài ngày',
  CountdownPhase.imminent => 'Trong 24 giờ',
  CountdownPhase.today => 'Hôm nay',
  CountdownPhase.past => 'Đã qua',
};

/// One theme in the carousel: a still miniature of the theme and its name.
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.theme,
    this.badge,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final EventTheme theme;
  final IconData? badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Chủ đề $label',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 104,
          margin: const EdgeInsets.only(right: MomentDims.sm),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? MomentColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: EventBackground(
            theme: theme,
            phase: CountdownPhase.soon,
            profile: MotionProfile.still,
            scrim: BackgroundScrim.none,
            radius: BorderRadius.circular(16),
            child: Stack(
              children: [
                ThemeGlassPane(theme: theme, radius: 16),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badge != null)
                        Icon(badge, color: Colors.white, size: 18)
                      else
                        const SizedBox(height: 18),
                      const Spacer(),
                      Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          shadows: [
                            Shadow(blurRadius: 4, color: Colors.black54),
                          ],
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
    );
  }
}
