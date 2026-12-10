import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_inventory/core/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads and persists the selected theme mode', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    final provider = await ThemeProvider.load();
    expect(provider.themeMode, ThemeMode.dark);

    await provider.setThemeMode(ThemeMode.light);
    final restored = await ThemeProvider.load();
    expect(restored.themeMode, ThemeMode.light);
    provider.dispose();
    restored.dispose();
  });
}
