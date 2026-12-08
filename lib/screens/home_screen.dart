import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/screens/dashboard_screen.dart';
import 'package:smart_inventory/screens/history_screen.dart';
import 'package:smart_inventory/screens/profile_screen.dart';
import 'package:smart_inventory/screens/products_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  HistoryProvider? _historyProvider;
  int _lastHistoryNavigationRequest = 0;

  static const List<String> _titles = [
    'Dashboard',
    'Products',
    'History',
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
    }
  }

  void _showLowStockProducts() {
    unawaited(context.read<ProductProvider>().showLowStockOnly());
    setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('$appName · ${_titles[_selectedIndex]}'),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(onShowLowStock: _showLowStockProducts),
          const ProductsScreen(),
          const HistoryScreen(),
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
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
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
