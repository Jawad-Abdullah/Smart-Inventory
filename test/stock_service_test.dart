import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/data/repositories/stock_history_repository.dart';
import 'package:smart_inventory/data/repositories/stock_repository.dart';
import 'package:smart_inventory/services/stock_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late StockService service;
  late StockHistoryRepository historyRepository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await database.execute('PRAGMA foreign_keys = ON');
    await database.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity >= 0),
        is_deleted INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE stock_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        change_amount INTEGER NOT NULL,
        quantity_after INTEGER NOT NULL CHECK (quantity_after >= 0),
        reason TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products (id),
        FOREIGN KEY (user_id) REFERENCES users (id)
      )
    ''');
    await database.insert('users', {'id': 7, 'name': 'Admin User'});
    await database.insert(
      'products',
      {
        'id': 3,
        'name': 'Test Product',
        'quantity': 10,
        'is_deleted': 0,
        'updated_at': '2025-01-01T00:00:00',
      },
    );
    service = StockService(
      repository: StockRepository(databaseProvider: () async => database),
    );
    historyRepository = StockHistoryRepository(
      databaseProvider: () async => database,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('IN adds stock and creates positive history with final quantity',
      () async {
    await service.changeStock(
      productId: 3,
      type: StockChangeType.inStock,
      amount: 5,
      reason: 'Restock',
      userId: 7,
    );

    expect(await _productQuantity(database), 15);
    final history = await historyRepository.getHistory(productId: 3);
    expect(history.single.changeAmount, 5);
    expect(history.single.quantityAfter, 15);
    expect(history.single.productName, 'Test Product');
    expect(history.single.userName, 'Admin User');
  });

  test('OUT subtracts stock and creates negative history', () async {
    await service.changeStock(
      productId: 3,
      type: StockChangeType.outStock,
      amount: 4,
      reason: 'Customer sale',
      userId: 7,
    );

    expect(await _productQuantity(database), 6);
    final history = await historyRepository.getHistory(productId: 3);
    expect(history.single.changeAmount, -4);
    expect(history.single.quantityAfter, 6);
  });

  test('stock result identifies low-stock threshold and out-of-stock changes',
      () async {
    final lowStockResult = await service.changeStock(
      productId: 3,
      type: StockChangeType.outStock,
      amount: 6,
      reason: 'Stock adjustment',
      userId: 7,
    );

    expect(lowStockResult.quantityBefore, 10);
    expect(lowStockResult.quantityAfter, 4);
    expect(lowStockResult.isLowStock, isTrue);
    expect(lowStockResult.becameLowStock, isTrue);
    expect(lowStockResult.isOutOfStock, isFalse);

    final outOfStockResult = await service.changeStock(
      productId: 3,
      type: StockChangeType.outStock,
      amount: 4,
      reason: 'Final sale',
      userId: 7,
    );
    expect(outOfStockResult.isOutOfStock, isTrue);
    expect(outOfStockResult.isLowStock, isTrue);
    expect(outOfStockResult.becameLowStock, isFalse);
  });

  test('rejects outgoing quantity greater than available stock', () async {
    await expectLater(
      service.changeStock(
        productId: 3,
        type: StockChangeType.outStock,
        amount: 11,
        reason: 'Customer sale',
        userId: 7,
      ),
      throwsA(
        isA<StockException>().having(
          (error) => error.message,
          'message',
          'Insufficient stock',
        ),
      ),
    );
    await _expectUnchanged(database, historyRepository);
  });

  test('rejects zero, negative, and fractional amounts', () async {
    for (final amount in <num>[0, -1, 1.5]) {
      await expectLater(
        service.changeStock(
          productId: 3,
          type: StockChangeType.inStock,
          amount: amount,
          reason: 'Stock correction',
          userId: 7,
        ),
        throwsA(isA<StockException>()),
      );
    }
    await _expectUnchanged(database, historyRepository);
  });

  test('rejects reasons shorter than three characters', () async {
    await expectLater(
      service.changeStock(
        productId: 3,
        type: StockChangeType.inStock,
        amount: 1,
        reason: ' x ',
        userId: 7,
      ),
      throwsA(isA<StockException>()),
    );
    await _expectUnchanged(database, historyRepository);
  });

  test('rejects missing and soft-deleted products', () async {
    await expectLater(
      service.changeStock(
        productId: 999,
        type: StockChangeType.inStock,
        amount: 1,
        reason: 'Restock',
        userId: 7,
      ),
      throwsA(isA<StockException>()),
    );
    await database.update(
      'products',
      {'is_deleted': 1},
      where: 'id = ?',
      whereArgs: [3],
    );
    await expectLater(
      service.changeStock(
        productId: 3,
        type: StockChangeType.inStock,
        amount: 1,
        reason: 'Restock',
        userId: 7,
      ),
      throwsA(isA<StockException>()),
    );
    expect(await historyRepository.getHistory(), isEmpty);
  });

  test('rolls back quantity update if history insert fails', () async {
    await expectLater(
      service.changeStock(
        productId: 3,
        type: StockChangeType.inStock,
        amount: 6,
        reason: 'Restock',
        userId: 999,
      ),
      throwsA(isA<DatabaseException>()),
    );

    await _expectUnchanged(database, historyRepository);
  });

  test('history supports filters, count, and pagination', () async {
    await service.changeStock(
      productId: 3,
      type: StockChangeType.inStock,
      amount: 1,
      reason: 'Restock one',
      userId: 7,
    );
    await service.changeStock(
      productId: 3,
      type: StockChangeType.outStock,
      amount: 1,
      reason: 'Sale one',
      userId: 7,
    );

    final firstPage = await historyRepository.getHistory(
      userId: 7,
      limit: 1,
      offset: 0,
    );
    final byDate = await historyRepository.getHistory(
      fromDate: DateTime.now().subtract(const Duration(minutes: 1)),
      toDate: DateTime.now().add(const Duration(minutes: 1)),
    );

    expect(firstPage, hasLength(1));
    expect(firstPage.single.changeAmount, -1);
    expect(
      await historyRepository.getHistoryCount(productId: 3, userId: 7),
      2,
    );
    expect(byDate, hasLength(2));
  });
}

Future<int> _productQuantity(Database database) async {
  final rows = await database.query(
    'products',
    columns: ['quantity'],
    where: 'id = ?',
    whereArgs: [3],
  );
  return rows.single['quantity'] as int;
}

Future<void> _expectUnchanged(
  Database database,
  StockHistoryRepository historyRepository,
) async {
  expect(await _productQuantity(database), 10);
  expect(await historyRepository.getHistory(), isEmpty);
}
