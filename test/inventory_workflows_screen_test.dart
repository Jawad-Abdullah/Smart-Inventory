import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/data/repositories/dashboard_repository.dart';
import 'package:smart_inventory/data/repositories/stock_repository.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/screens/cycle_count_screen.dart';
import 'package:smart_inventory/screens/receive_inventory_screen.dart';
import 'package:smart_inventory/services/product_service.dart';
import 'package:smart_inventory/services/stock_service.dart';

void main() {
  testWidgets('staff can receive stock and save a movement', (tester) async {
    final stockProvider = _TestStockProvider();
    await _pumpFlow(
      tester,
      stockProvider: stockProvider,
      screen: const ReceiveInventoryScreen(),
    );

    await tester.enterText(
      find.byKey(const ValueKey('receive-quantity')),
      '3',
    );
    await tester.tap(find.byKey(const ValueKey('receive-submit')));
    await tester.pumpAndSettle();

    expect(stockProvider.lastProductId, 7);
    expect(stockProvider.lastType, StockChangeType.inStock);
    expect(stockProvider.lastAmount, 3);
    expect(stockProvider.lastReason, 'Received delivery');
    expect(find.text('Received 3 units'), findsOneWidget);
  });

  testWidgets('cycle count applies a real variance through stock service', (
    tester,
  ) async {
    final stockProvider = _TestStockProvider();
    await _pumpFlow(
      tester,
      stockProvider: stockProvider,
      screen: const CycleCountScreen(),
    );

    await tester.enterText(
      find.byKey(const ValueKey('cycle-count-value')),
      '7',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cycle-count-submit')));
    await tester.pumpAndSettle();

    expect(stockProvider.lastProductId, 7);
    expect(stockProvider.lastType, StockChangeType.inStock);
    expect(stockProvider.lastAmount, 3);
    expect(stockProvider.lastReason, contains('expected 4, counted 7'));
    expect(find.text('Count confirmed; stock adjusted by 3'), findsOneWidget);
  });
}

Future<void> _pumpFlow(
  WidgetTester tester, {
  required StockProvider stockProvider,
  required Widget screen,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _TestAuthProvider(),
        ),
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(service: _TestProductService()),
        ),
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider(
            repository: _TestDashboardRepository(),
          ),
        ),
        ChangeNotifierProvider<StockProvider>.value(value: stockProvider),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

class _TestAuthProvider extends AuthProvider {
  @override
  User? get currentUser => const User(
        id: 2,
        name: 'Staff User',
        email: 'staff@example.com',
        passwordHash: 'unused',
        role: 'Staff',
        createdAt: '2025-01-01T00:00:00.000',
      );
}

class _TestProductService extends ProductService {
  static const _product = Product(
    id: 7,
    name: 'Sample item',
    sku: 'SKU-007',
    quantity: 4,
    price: 12.5,
    categoryId: 1,
    categoryName: 'Tools',
    createdAt: '2025-01-01T00:00:00.000',
    updatedAt: '2025-01-01T00:00:00.000',
  );

  @override
  Future<List<Product>> getAll() async => const [_product];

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
      const [_product];

  @override
  Future<int> getProductsCount({
    String? search,
    int? categoryId,
    bool lowStockOnly = false,
  }) async =>
      1;
}

class _TestDashboardRepository extends DashboardRepository {
  @override
  Future<DashboardData> getDashboardData() async => const DashboardData(
        totalProducts: 1,
        totalStockQuantity: 4,
        totalStockValue: 50,
        lowStockCount: 1,
        outOfStockCount: 0,
        lowStockItems: [],
        categoryBreakdown: [],
        recentActivity: [],
      );
}

class _TestStockProvider extends StockProvider {
  int? lastProductId;
  StockChangeType? lastType;
  num? lastAmount;
  String? lastReason;

  @override
  Future<StockChangeResult?> changeStock({
    required int productId,
    required StockChangeType type,
    required num amount,
    required String reason,
    required int userId,
  }) async {
    lastProductId = productId;
    lastType = type;
    lastAmount = amount;
    lastReason = reason;
    return StockChangeResult(
      quantityBefore: 4,
      quantityAfter: type == StockChangeType.inStock ? 4 + amount.toInt() : 4,
      changeAmount:
          type == StockChangeType.inStock ? amount.toInt() : -amount.toInt(),
    );
  }
}
