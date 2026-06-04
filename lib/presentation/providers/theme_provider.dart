import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/services/theme_service.dart';

final themeServiceProvider = Provider<ThemeService>((ref) {
  return ThemeService();
});

class ThemeNotifier extends StateNotifier<String> {
  ThemeNotifier() : super('system');

  Future<void> loadTheme() async {
    final mode = await ThemeService.getSavedThemeMode();
    state = mode;
  }

  Future<void> setTheme(String mode) async {
    await ThemeService.setThemeMode(mode);
    state = mode;
  }

  Future<void> toggleTheme() async {
    final newMode = state == 'dark' ? 'light' : 'dark';
    await setTheme(newMode);
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, String>((ref) {
  return ThemeNotifier();
});

final isDarkModeProvider = FutureProvider<bool>((ref) async {
  return await ThemeService.isDarkMode();
});
