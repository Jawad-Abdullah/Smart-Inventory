import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/screens/cycle_count_screen.dart';
import 'package:smart_inventory/screens/dashboard_screen.dart';
import 'package:smart_inventory/screens/history_screen.dart';
import 'package:smart_inventory/screens/profile_screen.dart';
import 'package:smart_inventory/screens/products_screen.dart';
import 'package:smart_inventory/screens/receive_inventory_screen.dart';
import 'package:smart_inventory/screens/reports_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final GlobalKey<ReportsScreenState> _reportsKey =
      GlobalKey<ReportsScreenState>();
  HistoryProvider? _historyProvider;
  int _lastHistoryNavigationRequest = 0;

  static const List<String> _titles = [
    'Dashboard',
    'Inventory',
    'Activity',
    'Reports',
    'Profile',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<HistoryProvider>();
    if (identical(provider, _historyProvider)) {
      return;
    }
    _historyProvider?.removeListener(_onHistoryChanged);
    _historyProvider = provider;
    _lastHistoryNavigationRequest = provider.historyNavigationRequest;
    provider.addListener(_onHistoryChanged);
  }

  @override
  void dispose() {
    _historyProvider?.removeListener(_onHistoryChanged);
    super.dispose();
  }

  void _onHistoryChanged() {
    final provider = _historyProvider;
    if (provider == null ||
        provider.historyNavigationRequest == _lastHistoryNavigationRequest) {
      return;
    }
    _lastHistoryNavigationRequest = provider.historyNavigationRequest;
    if (mounted) {
      setState(() => _selectedIndex = 2);
    }
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    if (index == 0) {
      unawaited(context.read<DashboardProvider>().refresh());
    } else if (index == 3) {
      unawaited(_reportsKey.currentState?.refresh());
    }
  }

  void _showLowStockProducts() {
    unawaited(context.read<ProductProvider>().showLowStockOnly());
    setState(() => _selectedIndex = 1);
  }

  Future<void> _openFlow(Widget screen) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) {
      await Future.wait([
        context.read<DashboardProvider>().refresh(),
        context.read<ProductProvider>().loadProducts(),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final userName = context.select<AuthProvider, String?>(
      (provider) => provider.currentUser?.name,
    );
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              appName,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    letterSpacing: 0.3,
                  ),
            ),
            Text(_titles[_selectedIndex]),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Tooltip(
              message: userName ?? 'Profile',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _selectTab(4),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: colorScheme.primary.withAlpha(28),
                  foregroundColor: colorScheme.primary,
                  child: Text(
                    userName == null || userName.trim().isEmpty
                        ? '?'
                        : userName.trim().substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(
            onShowLowStock: _showLowStockProducts,
            onReceiveInventory: () => _openFlow(
              const ReceiveInventoryScreen(),
            ),
            onCycleCount: () => _openFlow(const CycleCountScreen()),
            onShowReports: () => _selectTab(3),
          ),
          const ProductsScreen(),
          const HistoryScreen(),
          ReportsScreen(key: _reportsKey),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _selectTab,
        backgroundColor: colorScheme.surface,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: colorScheme.onSurfaceVariant,
        elevation: 4,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Inventory',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Activity',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.insights_outlined),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
