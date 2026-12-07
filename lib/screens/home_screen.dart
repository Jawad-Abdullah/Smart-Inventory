import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/providers/history_provider.dart';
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

  static const List<String> _titles = ['Products', 'History', 'Profile'];

  final List<Widget> _pages = const [
    ProductsScreen(),
    HistoryScreen(),
    ProfileScreen(),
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
      setState(() => _selectedIndex = 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$appName · ${_titles[_selectedIndex]}'),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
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
