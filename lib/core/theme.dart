import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  static const Color _seedColor = Color(0xFF176B67);

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: const Color(0xFFF7F9F8),
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
    ),
  );
}

class ThemeProvider extends ChangeNotifier {
  ThemeProvider({
    ThemeMode themeMode = ThemeMode.system,
    SharedPreferences? preferences,
  })  : _preferences = preferences,
        _themeMode = themeMode;

  static const String _themePreferenceKey = 'theme_mode';

  final SharedPreferences? _preferences;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  static Future<ThemeProvider> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedMode = preferences.getString(_themePreferenceKey);
    final mode = switch (savedMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return ThemeProvider(themeMode: mode, preferences: preferences);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    await preferences.setString(_themePreferenceKey, value);
    _themeMode = mode;
    notifyListeners();
  }
}
