import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/providers/user_management_provider.dart';
import 'package:smart_inventory/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeProvider = await ThemeProvider.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider<CategoryProvider>(
          create: (_) => CategoryProvider(),
        ),
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider(),
        ),
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(),
        ),
        ChangeNotifierProvider<StockProvider>(
          create: (_) => StockProvider(),
        ),
        ChangeNotifierProvider<HistoryProvider>(
          create: (_) => HistoryProvider(),
        ),
        ChangeNotifierProvider<UserManagementProvider>(
          create: (_) => UserManagementProvider(),
        ),
      ],
      child: const SmartInventoryApp(),
    ),
  );
}

class SmartInventoryApp extends StatelessWidget {
  const SmartInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: context.watch<ThemeProvider>().themeMode,
      home: const _DatabaseStartupScreen(),
    );
  }
}

class _DatabaseStartupScreen extends StatefulWidget {
  const _DatabaseStartupScreen();

  @override
  State<_DatabaseStartupScreen> createState() => _DatabaseStartupScreenState();
}

class _DatabaseStartupScreenState extends State<_DatabaseStartupScreen> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _initializeDatabase();
  }

  Future<void> _initializeDatabase() async {
    await DatabaseHelper.instance.database;
  }

  void _retry() {
    setState(() {
      _initialization = _initializeDatabase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('The local database could not be opened.'),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return const SplashScreen();
      },
    );
  }
}
