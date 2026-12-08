import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/data/repositories/dashboard_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late DashboardRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await database.execute('PRAGMA foreign_keys = ON');
    await database.execute(
      'CREATE TABLE categories (id INTEGER PRIMARY KEY, name TEXT NOT NULL)',
    );
    await database.execute(
      'CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL)',
    );
    await database.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        sku TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        price REAL NOT NULL,
        category_id INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');
    await database.execute('''
      CREATE TABLE stock_history (
        id INTEGER PRIMARY KEY,
        product_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        change_amount INTEGER NOT NULL,
        quantity_after INTEGER NOT NULL,
        reason TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products (id),
        FOREIGN KEY (user_id) REFERENCES users (id)
      )
    ''');

    await database.insert('categories', {'id': 1, 'name': 'Tools'});
    await database.insert('categories', {'id': 2, 'name': 'Food'});
    await database.insert('categories', {'id': 3, 'name': 'Empty'});
    await database.insert('users', {'id': 1, 'name': 'Alex'});

    await _insertProduct(
      database,
      id: 1,
      name: 'Alpha',
      sku: 'A-1',
      quantity: 8,
      price: 100,
      categoryId: 1,
    );
    await _insertProduct(
      database,
      id: 2,
      name: 'Beta',
      sku: 'B-2',
      quantity: 2,
      price: 50,
      categoryId: 1,
    );
    await _insertProduct(
      database,
      id: 3,
      name: 'Gamma',
      sku: 'G-3',
      quantity: 4,
      price: 30,
      categoryId: 2,
    );
    await _insertProduct(
      database,
      id: 4,
      name: 'Delta',
      sku: 'D-4',
      quantity: 0,
      price: 150,
      categoryId: 2,
    );
    await _insertProduct(
      database,
      id: 5,
      name: 'Epsilon',
      sku: 'E-5',
      quantity: 3,
      price: 20,
      categoryId: 2,
    );
    await _insertProduct(
      database,
      id: 6,
      name: 'Zeta',
      sku: 'Z-6',
      quantity: 1,
      price: 200,
      categoryId: 2,
    );
    await _insertProduct(
      database,
      id: 7,
      name: 'Eta',
      sku: 'ET-7',
      quantity: 4,
      price: 10,
      categoryId: 2,
    );
    await _insertProduct(
      database,
      id: 8,
      name: 'Deleted',
      sku: 'X-8',
      quantity: 0,
      price: 999,
      categoryId: 3,
      isDeleted: true,
    );

    for (var index = 0; index < 12; index++) {
      final timestamp =
          DateTime(2025, 1, 1).add(Duration(minutes: index)).toIso8601String();
      await database.insert('stock_history', {
        'id': index + 1,
        'product_id': 1,
        'user_id': 1,
        'change_amount': index.isEven ? 1 : -1,
        'quantity_after': 8,
        'reason': 'Test change $index',
        'created_at': timestamp,
      });
    }

    repository = DashboardRepository(databaseProvider: () async => database);
  });

  tearDown(() async {
    await database.close();
  });

  test('aggregates only active products and orders low stock items', () async {
    final dashboard = await repository.getDashboardData();

    expect(dashboard.totalProducts, 7);
    expect(dashboard.totalStockQuantity, 22);
    expect(dashboard.totalStockValue, 1320);
    expect(dashboard.lowStockCount, 6);
    expect(dashboard.outOfStockCount, 1);
    expect(
      dashboard.lowStockItems.map((product) => product.name).toList(),
      ['Delta', 'Zeta', 'Beta', 'Epsilon', 'Eta'],
    );
    expect(dashboard.lowStockItems, hasLength(5));
  });

  test('groups category counts and loads the ten newest activities', () async {
    final dashboard = await repository.getDashboardData();

    expect(
      dashboard.categoryBreakdown
          .map((category) => (category.categoryName, category.productCount))
          .toList(),
      [('Food', 5), ('Tools', 2), ('Empty', 0)],
    );
    expect(dashboard.recentActivity, hasLength(10));
    expect(dashboard.recentActivity.first.reason, 'Test change 11');
    expect(dashboard.recentActivity.last.reason, 'Test change 2');
    expect(dashboard.recentActivity.first.productName, 'Alpha');
    expect(dashboard.recentActivity.first.userName, 'Alex');
  });
}

Future<void> _insertProduct(
  Database database, {
  required int id,
  required String name,
  required String sku,
  required int quantity,
  required double price,
  required int categoryId,
  bool isDeleted = false,
}) async {
  final timestamp = DateTime(2025).toIso8601String();
  await database.insert('products', {
    'id': id,
    'name': name,
    'sku': sku,
    'quantity': quantity,
    'price': price,
    'category_id': categoryId,
    'is_deleted': isDeleted ? 1 : 0,
    'created_at': timestamp,
    'updated_at': timestamp,
  });
}
