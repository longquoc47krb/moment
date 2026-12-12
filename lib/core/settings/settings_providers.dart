import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kNotificationsEnabledKey = 'notifications_enabled';

/// Overridden in main() with the real instance.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider not overridden'),
);

const _kThemeMode = 'theme_mode';
const _kOnboardingDone = 'onboarding_done';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final name = ref.read(sharedPrefsProvider).getString(_kThemeMode);
    return ThemeMode.values.asNameMap()[name] ??
        ThemeMode.dark; // Aurora Dark is the default
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(sharedPrefsProvider).setString(_kThemeMode, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// A persisted boolean preference.
class BoolPrefNotifier extends Notifier<bool> {
  BoolPrefNotifier(this.key, this.defaultValue);
  final String key;
  final bool defaultValue;

  @override
  bool build() => ref.read(sharedPrefsProvider).getBool(key) ?? defaultValue;

  Future<void> set(bool value) async {
    state = value;
    await ref.read(sharedPrefsProvider).setBool(key, value);
  }
}

/// Official public holidays shown on the calendar.
final officialHolidaysProvider = NotifierProvider<BoolPrefNotifier, bool>(
  () => BoolPrefNotifier('holidays_official', true),
);

/// Traditional observances (rằm, Vu Lan, Trung Thu...) shown on the calendar.
final traditionalHolidaysProvider = NotifierProvider<BoolPrefNotifier, bool>(
  () => BoolPrefNotifier('holidays_traditional', true),
);

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.read(sharedPrefsProvider).getBool(_kOnboardingDone) ?? false;

  Future<void> complete() async {
    state = true;
    await ref.read(sharedPrefsProvider).setBool(_kOnboardingDone, true);
  }
}

final onboardingDoneProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);

/// Master switch for all notifications.
final notificationsEnabledProvider = NotifierProvider<BoolPrefNotifier, bool>(
  () => BoolPrefNotifier(kNotificationsEnabledKey, true),
);
