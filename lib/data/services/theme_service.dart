import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  static const String _themeKey = 'app_theme_mode';

  /// Get saved theme mode
  static Future<String> getSavedThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'system'; // system, light, dark
  }

  /// Save theme mode
  static Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode);
  }

  /// Check if dark mode
  static Future<bool> isDarkMode() async {
    final mode = await getSavedThemeMode();
    return mode == 'dark';
  }
}
