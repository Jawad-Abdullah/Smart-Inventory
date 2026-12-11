import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/screens/profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses the requested emerald inventory palette and Inter font', () {
    expect(AppTheme.light.colorScheme.primary, const Color(0xFF10B981));
    expect(AppTheme.light.scaffoldBackgroundColor, const Color(0xFFF8FAFC));
    expect(AppTheme.light.cardTheme.color, Colors.white);
    expect(AppTheme.light.colorScheme.onSurface, const Color(0xFF172033));
    expect(AppTheme.light.colorScheme.tertiary, const Color(0xFFF59E0B));
    expect(AppTheme.light.colorScheme.error, const Color(0xFFEF4444));
    expect(AppTheme.light.textTheme.bodyMedium?.fontFamily, 'Inter');
  });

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

  testWidgets('profile theme selector toggles and persists dark mode',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeProvider = await ThemeProvider.load();
    final authProvider = _TestAuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: themeProvider,
        child: Consumer<ThemeProvider>(
          builder: (context, theme, _) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: theme.themeMode,
            home: ChangeNotifierProvider<AuthProvider>.value(
              value: authProvider,
              child: const Scaffold(body: ProfileScreen()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();

    expect(themeProvider.themeMode, ThemeMode.dark);
    expect(
      SharedPreferences.getInstance().then(
        (preferences) => preferences.getString('theme_mode'),
      ),
      completion('dark'),
    );
    themeProvider.dispose();
    authProvider.dispose();
  });
}

class _TestAuthProvider extends AuthProvider {
  @override
  User? get currentUser => const User(
        id: 1,
        name: 'Test Admin',
        email: 'admin@example.com',
        passwordHash: 'unused',
        role: 'Admin',
        createdAt: '2025-01-01T00:00:00.000',
      );
}
