import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/safe_notifier.dart';

/// Light or dark mode and the color theme. Saved on the phone,
/// so the choice is still there the next time the app opens.
class SettingsProvider extends ChangeNotifier with SafeNotifier {
  static const _modeKey = 'theme_mode';
  static const _accentKey = 'theme_accent';

  ThemeMode _themeMode = ThemeMode.light;
  AppAccent _accent = AppAccent.teal;

  ThemeMode get themeMode => _themeMode;
  AppAccent get accent => _accent;
  bool get isDark => _themeMode == ThemeMode.dark;

  /// Reads the saved choices. Called once in main.dart before the app starts.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    _themeMode =
        prefs.getString(_modeKey) == 'dark' ? ThemeMode.dark : ThemeMode.light;

    final savedAccent = prefs.getString(_accentKey);
    _accent = AppAccent.values.firstWhere(
      (a) => a.name == savedAccent,
      orElse: () => AppAccent.teal,
    );

    notifyListeners();
  }

  Future<void> setDarkMode(bool dark) async {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners(); // applies right away

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, dark ? 'dark' : 'light');
  }

  Future<void> setAccent(AppAccent accent) async {
    _accent = accent;
    notifyListeners(); // applies right away

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accentKey, accent.name);
  }
}