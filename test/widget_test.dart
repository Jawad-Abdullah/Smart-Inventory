import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/data/repositories/dashboard_repository.dart';
import 'package:smart_inventory/data/repositories/stock_history_repository.dart';
import 'package:smart_inventory/screens/home_screen.dart';
import 'package:smart_inventory/services/category_service.dart';
import 'package:smart_inventory/services/product_service.dart';
import 'package:smart_inventory/widgets/admin_only.dart';

void main() {
  testWidgets('home screen switches between its five tabs', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider(),
          ),
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => _TestAuthProvider(_testUser(role: 'Staff')),
          ),
          ChangeNotifierProvider<CategoryProvider>(
            create: (_) => CategoryProvider(service: _TestCategoryService()),
          ),
          ChangeNotifierProvider<DashboardProvider>(
            create: (_) => DashboardProvider(
              repository: _TestDashboardRepository(),
            ),
          ),
          ChangeNotifierProvider<ProductProvider>(
            create: (_) => ProductProvider(service: _TestProductService()),
          ),
          ChangeNotifierProvider<HistoryProvider>(
            create: (_) => HistoryProvider(
              repository: _TestStockHistoryRepository(),
            ),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    await tester.pumpAndSettle();
    final navigationBar =
        tester.widget<BottomNavigationBar>(find.byType(BottomNavigationBar));
    final colorScheme =
        Theme.of(tester.element(find.byType(HomeScreen))).colorScheme;
    expect(navigationBar.items, hasLength(5));
    expect(navigationBar.backgroundColor, colorScheme.surface);
    expect(navigationBar.selectedItemColor, colorScheme.primary);
    expect(navigationBar.unselectedItemColor, colorScheme.onSurfaceVariant);
    expect(find.text('Warehouse overview'), findsOneWidget);
    await tester.tap(find.text('Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('No products yet'), findsOneWidget);
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('No stock history found'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Staff'), findsOneWidget);
    expect(find.text('Admin tools'), findsNothing);
    expect(find.text('Manage users'), findsNothing);
    expect(find.text('Generate 200 sample products'), findsNothing);
    expect(find.text('Delete sample products'), findsNothing);
  });

  testWidgets('admin-only widget follows the current user role', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        key: const ValueKey('staff-provider'),
        create: (_) => _TestAuthProvider(_testUser(role: 'Staff')),
        child: const MaterialApp(
          home: Scaffold(body: AdminOnly(child: Text('Admin tools'))),
        ),
      ),
    );
    expect(find.text('Admin tools'), findsNothing);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        key: const ValueKey('admin-provider'),
        create: (_) => _TestAuthProvider(_testUser(role: 'Admin')),
        child: const MaterialApp(
          home: Scaffold(body: AdminOnly(child: Text('Admin tools'))),
        ),
      ),
    );
    expect(find.text('Admin tools'), findsOneWidget);
  });
}

User _testUser({required String role}) {
  return User(
    id: 1,
    name: 'Test User',
    email: 'test@example.com',
    passwordHash: 'not-used',
    role: role,
    createdAt: '2025-01-01T00:00:00.000',
  );
}

class _TestAuthProvider extends AuthProvider {
  _TestAuthProvider(this._user);

  final User _user;

  @override
  User? get currentUser => _user;
}

class _TestCategoryService extends CategoryService {
  @override
  Future<List<Category>> getAll() async => const [];
}

class _TestProductService extends ProductService {
  @override
  Future<List<Product>> getAll() async => const [];

  @override
  Future<List<Product>> getProducts({
    String? search,
    int? categoryId,
    String sortBy = 'created_at',
    String order = 'DESC',
    bool lowStockOnly = false,
    int limit = 10,
    int offset = 0,
  }) async =>
      const [];

  @override
  Future<int> getProductsCount({
    String? search,
    int? categoryId,
    bool lowStockOnly = false,
  }) async =>
      0;
}

class _TestStockHistoryRepository extends StockHistoryRepository {
  @override
  Future<List<StockHistory>> getHistory({
    int? productId,
    int? userId,
    String? search,
    DateTime? fromDate,
    DateTime? toDate,
    int limit = 10,
    int offset = 0,
  }) async =>
      const [];

  @override
  Future<int> getHistoryCount({
    int? productId,
    int? userId,
    String? search,
    DateTime? fromDate,
    DateTime? toDate,
  }) async =>
      0;
}

class _TestDashboardRepository extends DashboardRepository {
  @override
  Future<DashboardData> getDashboardData() async => const DashboardData(
        totalProducts: 0,
        totalStockQuantity: 0,
        totalStockValue: 0,
        lowStockCount: 0,
        outOfStockCount: 0,
        lowStockItems: [],
        categoryBreakdown: [],
        recentActivity: [],
      );
}
