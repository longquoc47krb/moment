import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/entities.dart';
import '../../domain/event_theme/event_theme.dart';
import '../settings/settings_providers.dart';
import '../theme/presets.dart';

/// Master switch for animated event backgrounds.
final animationsEnabledProvider = NotifierProvider<BoolPrefNotifier, bool>(
  () => BoolPrefNotifier('event_anim_enabled', true),
);

class MotionLevelNotifier extends Notifier<MotionLevel> {
  static const _key = 'event_motion_level';

  @override
  MotionLevel build() {
    final name = ref.read(sharedPrefsProvider).getString(_key);
    return MotionLevel.values.asNameMap()[name] ?? MotionLevel.medium;
  }

  Future<void> set(MotionLevel level) async {
    state = level;
    await ref.read(sharedPrefsProvider).setString(_key, level.name);
  }
}

final motionLevelProvider = NotifierProvider<MotionLevelNotifier, MotionLevel>(
  MotionLevelNotifier.new,
);

/// Theme used by events that did not pick one: [themeAuto] detects it from the
/// title, [themeNone] disables it, otherwise a theme id.
class DefaultThemeNotifier extends Notifier<String> {
  static const _key = 'event_default_theme';

  @override
  String build() => ref.read(sharedPrefsProvider).getString(_key) ?? themeAuto;

  Future<void> set(String id) async {
    state = id;
    await ref.read(sharedPrefsProvider).setString(_key, id);
  }
}

final defaultThemeProvider = NotifierProvider<DefaultThemeNotifier, String>(
  DefaultThemeNotifier.new,
);

/// Android battery-saver state, refreshed whenever the app returns to the
/// foreground. Anywhere without the native channel it is simply false.
class PowerSaveNotifier extends Notifier<bool> with WidgetsBindingObserver {
  static const _channel = MethodChannel('moment/system');

  @override
  bool build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
    _refresh();
    return false;
  }

  Future<void> _refresh() async {
    try {
      final v = await _channel.invokeMethod<bool>('isPowerSaveMode');
      state = v ?? false;
    } catch (_) {
      state = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }
}

final powerSaveProvider = NotifierProvider<PowerSaveNotifier, bool>(
  PowerSaveNotifier.new,
);

/// The theme to draw for [c], or null for the plain gradient.
EventTheme? themeForCountdown(Countdown c, String defaultId) => resolveTheme(
  themeId: c.themeId,
  themeJson: c.themeJson,
  title: c.title,
  fallbackColors: [
    for (final col in gradientAt(c.gradientIndex).colors) col.toARGB32(),
  ],
  defaultId: defaultId,
);
