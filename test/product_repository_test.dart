import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/repositories/category_repository.dart';
import 'package:smart_inventory/data/repositories/product_repository.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/services/product_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late ProductRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await database.execute(
      'CREATE TABLE categories (id INTEGER PRIMARY KEY, name TEXT NOT NULL)',
    );
    await database.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sku TEXT NOT NULL UNIQUE,
        quantity INTEGER NOT NULL,
        price REAL NOT NULL,
        category_id INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.insert('categories', {'id': 1, 'name': 'Tools'});
    await database.insert('categories', {'id': 2, 'name': 'Food'});
    repository = ProductRepository(databaseProvider: () async => database);
    await _insertProduct(
      database,
      name: 'Alpha Drill',
      sku: 'DR-1',
      categoryId: 1,
      quantity: 8,
      price: 100,
      createdAt: '2024-01-01T00:00:00',
    );
    await _insertProduct(
      database,
      name: 'Beta Screw',
      sku: 'SC-2',
      categoryId: 1,
      quantity: 2,
      price: 50,
      createdAt: '2024-01-02T00:00:00',
    );
    await _insertProduct(
      database,
      name: 'Gamma Apple',
      sku: 'AP-3',
      categoryId: 2,
      quantity: 4,
      price: 30,
      createdAt: '2024-01-03T00:00:00',
    );
    await _insertProduct(
      database,
      name: 'Delta Drill',
      sku: 'D-4',
      categoryId: 2,
      quantity: 0,
      price: 150,
      createdAt: '2024-01-04T00:00:00',
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('search matches names and SKUs case-insensitively', () async {
    final byName = await repository.getProducts(search: 'dRiLl');
    final bySku = await repository.getProducts(search: 'sc-2');

    expect(
        byName.map((product) => product.name), ['Delta Drill', 'Alpha Drill']);
    expect(bySku.single.name, 'Beta Screw');
    expect(await repository.getProductsCount(search: 'dRiLl'), 2);
  });

  test('category filter returns only products in the category', () async {
    final products = await repository.getProducts(categoryId: 1);

    expect(
        products.map((product) => product.name), ['Beta Screw', 'Alpha Drill']);
    expect(await repository.getProductsCount(categoryId: 1), 2);
  });

  test('sorts by whitelisted field and order', () async {
    final ascending = await repository.getProducts(
      sortBy: 'price',
      order: 'ASC',
    );
    final descending = await repository.getProducts(
      sortBy: 'price',
      order: 'DESC',
    );

    expect(ascending.map((product) => product.price), [30, 50, 100, 150]);
    expect(descending.map((product) => product.price), [150, 100, 50, 30]);
    await expectLater(
      repository.getProducts(sortBy: 'price; DROP TABLE products'),
      throwsArgumentError,
    );
  });

  test('filters low-stock items consistently in list and count', () async {
    final products = await repository.getProducts(lowStockOnly: true);

    expect(products.map((product) => product.name),
        ['Delta Drill', 'Gamma Apple', 'Beta Screw']);
    expect(
      await repository.getProductsCount(lowStockOnly: true),
      products.length,
    );
  });

  test('applies pagination limit and offset', () async {
    final secondPage = await repository.getProducts(limit: 2, offset: 2);

    expect(secondPage.map((product) => product.name),
        ['Beta Screw', 'Alpha Drill']);
    expect(await repository.getProductsCount(), 4);
  });

  test('handles an empty inventory and paginates 501 products', () async {
    await database.delete('products');
    expect(await repository.getProducts(), isEmpty);
    expect(await repository.getProductsCount(), 0);

    final batch = database.batch();
    for (var index = 0; index < 501; index++) {
      final timestamp = DateTime(2025, 1, 1)
          .add(Duration(seconds: index))
          .toIso8601String();
      batch.insert('products', {
        'name': 'Bulk item $index',
        'sku': 'BULK-$index',
        'quantity': index,
        'price': index + 1,
        'category_id': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      });
    }
    await batch.commit(noResult: true);

    expect(await repository.getProductsCount(), 501);
    expect(await repository.getProducts(limit: 10, offset: 0), hasLength(10));
    final lastPage = await repository.getProducts(limit: 10, offset: 500);
    expect(lastPage, hasLength(1));
    expect(lastPage.single.sku, 'BULK-0');
  });

  test('treats SQL injection text as a search value', () async {
    final products = await repository.getProducts(search: "' OR 1=1 --");

    expect(products, isEmpty);
    expect(await repository.getProductsCount(), 4);
  });

  test('sample products are returned as filtered, sorted pages by provider',
      () async {
    final service = ProductService(
      repository: repository,
      categoryRepository: _FakeCategoryRepository(),
    );
    final provider = ProductProvider(service: service);

    expect(await provider.generateSampleProducts(), 200);
    expect(provider.total, 204);
    expect(provider.list, hasLength(10));
    expect(provider.hasMore, isTrue);
    expect(provider.pageSize, 10);

    await provider.setCategory(1);
    expect(provider.list, isNotEmpty);
    expect(provider.list.every((product) => product.categoryId == 1), isTrue);

    await provider.setSort('price', 'ASC');
    expect(
      _isSortedByPriceAscending(provider.list),
      isTrue,
    );
    await provider.loadMore();
    expect(provider.page, 2);
    expect(provider.list, hasLength(20));
    expect(_isSortedByPriceAscending(provider.list), isTrue);

    await provider.toggleLowStock();
    expect(provider.list.every((product) => product.quantity < 5), isTrue);
    expect(
      provider.total,
      await service.getProductsCount(categoryId: 1, lowStockOnly: true),
    );

    provider.setSearch('Sample');
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(provider.list.every((product) => product.name.contains('Sample')),
        isTrue);
    expect(
      provider.total,
      await service.getProductsCount(
        search: 'Sample',
        categoryId: 1,
        lowStockOnly: true,
      ),
    );

    expect(await provider.deleteSampleProducts(), 200);
    expect(provider.total, 0);
    expect(provider.list, isEmpty);
    provider.dispose();
  });

}

Future<void> _insertProduct(
  Database database, {
  required String name,
  required String sku,
  required int categoryId,
  required int quantity,
  required double price,
  required String createdAt,
}) async {
  await database.insert(
    'products',
    {
      'name': name,
      'sku': sku,
      'category_id': categoryId,
      'quantity': quantity,
      'price': price,
      'created_at': createdAt,
      'updated_at': createdAt,
    },
  );
}

bool _isSortedByPriceAscending(List<Product> products) {
  for (var index = 1; index < products.length; index++) {
    if (products[index - 1].price > products[index].price) {
      return false;
    }
  }
  return true;
}

class _FakeCategoryRepository extends CategoryRepository {
  @override
  Future<List<Category>> getAll() async => const [
        Category(id: 1, name: 'Tools'),
        Category(id: 2, name: 'Food'),
      ];
}
