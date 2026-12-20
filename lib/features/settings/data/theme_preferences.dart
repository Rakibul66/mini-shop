import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ThemePreferences {
  Future<bool?> loadDarkMode();
  Future<void> saveDarkMode(bool enabled);
}

class SharedThemePreferences implements ThemePreferences {
  static const _key = 'mini_shop.dark_mode';

  @override
  Future<bool?> loadDarkMode() => SharedPreferencesAsync().getBool(_key);

  @override
  Future<void> saveDarkMode(bool enabled) =>
      SharedPreferencesAsync().setBool(_key, enabled);
}
