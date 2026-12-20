import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/theme_preferences.dart';

final themePreferencesProvider = Provider<ThemePreferences>(
  (ref) => SharedThemePreferences(),
);

final themeControllerProvider =
    StateNotifierProvider<ThemeController, ThemePreference>(
      (ref) => ThemeController(ref.watch(themePreferencesProvider)),
    );

class ThemePreference {
  const ThemePreference({this.darkMode, this.isBusy = false});

  final bool? darkMode;
  final bool isBusy;
}

class ThemeController extends StateNotifier<ThemePreference> {
  ThemeController(this._preferences)
    : super(const ThemePreference(isBusy: true)) {
    unawaited(_restore());
  }

  final ThemePreferences _preferences;

  Future<void> _restore() async {
    bool? saved;
    try {
      saved = await _preferences.loadDarkMode();
    } catch (_) {
      // The system theme is a usable fallback if local preferences fail to load.
    }
    if (mounted) state = ThemePreference(darkMode: saved);
  }

  Future<bool> setDarkMode(bool enabled) async {
    if (state.isBusy) return false;
    final previous = state.darkMode;
    state = ThemePreference(darkMode: previous, isBusy: true);
    try {
      await _preferences.saveDarkMode(enabled);
    } catch (_) {
      if (mounted) state = ThemePreference(darkMode: previous);
      return false;
    }
    if (!mounted) return false;
    state = ThemePreference(darkMode: enabled);
    return true;
  }
}
