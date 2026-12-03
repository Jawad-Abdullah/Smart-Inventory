import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/models/product.dart';

class ProductRepository {
  ProductRepository({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<int> insert(Product product) async {
    final database = await _databaseProvider();
    return database.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> update(Product product) async {
    final id = product.id;
    if (id == null) {
      throw const ProductRepositoryException('Product ID is required');
    }
    final database = await _databaseProvider();
    return database.update(
      'products',
      {
        'name': product.name,
        'sku': product.sku,
        'quantity': product.quantity,
        'price': product.price,
        'category_id': product.categoryId,
        'updated_at': product.updatedAt,
      },
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
  }

  Future<int> softDelete(int id) async {
    final database = await _databaseProvider();
    return database.update(
      'products',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
  }

  Future<Product?> getById(int id) async {
    final database = await _databaseProvider();
    final rows = await database.rawQuery(
      '''
      SELECT p.id, p.name, p.sku, p.quantity, p.price, p.category_id,
        p.is_deleted, p.created_at, p.updated_at, c.name AS category_name
      FROM products p
      INNER JOIN categories c ON c.id = p.category_id
      WHERE p.id = ? AND p.is_deleted = 0
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) {
      return null;
    }
    return Product.fromMap(rows.first);
  }

  Future<List<Product>> getAll() async {
    final database = await _databaseProvider();
    final rows = await database.rawQuery(
      '''
      SELECT p.id, p.name, p.sku, p.quantity, p.price, p.category_id,
        p.is_deleted, p.created_at, p.updated_at, c.name AS category_name
      FROM products p
      INNER JOIN categories c ON c.id = p.category_id
      WHERE p.is_deleted = 0
      ORDER BY p.created_at DESC, p.id DESC
      ''',
    );
    return rows.map(Product.fromMap).toList(growable: false);
  }

  Future<Product?> getBySku(String sku, {int? excludingId}) async {
    final database = await _databaseProvider();
    final where = excludingId == null
        ? 'sku = ? COLLATE NOCASE AND is_deleted = 0'
        : 'sku = ? COLLATE NOCASE AND id != ? AND is_deleted = 0';
    final whereArgs = excludingId == null ? [sku] : [sku, excludingId];
    final rows = await database.query(
      'products',
      columns: [
        'id',
        'name',
        'sku',
        'quantity',
        'price',
        'category_id',
        'is_deleted',
        'created_at',
        'updated_at'
      ],
      where: where,
      whereArgs: whereArgs,
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Product.fromMap(rows.first);
  }

  Future<List<Product>> getProducts({
    String? search,
    int? categoryId,
    String sortBy = 'created_at',
    String order = 'DESC',
    bool lowStockOnly = false,
    int limit = 10,
    int offset = 0,
  }) async {
    if (limit <= 0 || offset < 0) {
      throw ArgumentError(
          'Limit must be positive and offset cannot be negative');
    }
    final sortColumn = _sortColumns[sortBy];
    if (sortColumn == null) {
      throw ArgumentError.value(sortBy, 'sortBy', 'Unsupported sort column');
    }
    final normalizedOrder = order.toUpperCase();
    if (!_sortOrders.contains(normalizedOrder)) {
      throw ArgumentError.value(order, 'order', 'Unsupported sort order');
    }

    final filters = _buildFilters(
      search: search,
      categoryId: categoryId,
      lowStockOnly: lowStockOnly,
    );
    final database = await _databaseProvider();
    final rows = await database.rawQuery(
      '''
      SELECT p.id, p.name, p.sku, p.quantity, p.price, p.category_id,
        p.is_deleted, p.created_at, p.updated_at, c.name AS category_name
      FROM products p
      INNER JOIN categories c ON c.id = p.category_id
      ${filters.sql}
      ORDER BY p.$sortColumn $normalizedOrder, p.id DESC
      LIMIT ? OFFSET ?
      ''',
      [...filters.arguments, limit, offset],
    );
    return rows.map(Product.fromMap).toList(growable: false);
  }

  Future<int> getProductsCount({
    String? search,
    int? categoryId,
    bool lowStockOnly = false,
  }) async {
    final filters = _buildFilters(
      search: search,
      categoryId: categoryId,
      lowStockOnly: lowStockOnly,
    );
    final database = await _databaseProvider();
    final rows = await database.rawQuery(
      '''
      SELECT COUNT(*) AS product_count
      FROM products p
      ${filters.sql}
      ''',
      filters.arguments,
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<int> insertMany(List<Product> products) async {
    if (products.isEmpty) {
      return 0;
    }
    final database = await _databaseProvider();
    await database.transaction((transaction) async {
      final batch = transaction.batch();
      for (final product in products) {
        batch.insert(
          'products',
          product.toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }
      await batch.commit(noResult: true);
    });
    return products.length;
  }

  Future<int> softDeleteSamples() async {
    final database = await _databaseProvider();
    return database.update(
      'products',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'name LIKE ? AND is_deleted = 0',
      whereArgs: ['Sample%'],
    );
  }

  _ProductFilters _buildFilters({
    String? search,
    int? categoryId,
    required bool lowStockOnly,
  }) {
    final conditions = <String>['p.is_deleted = 0'];
    final arguments = <Object?>[];
    final normalizedSearch = search?.trim();
    if (normalizedSearch != null && normalizedSearch.isNotEmpty) {
      conditions.add(
        '(LOWER(p.name) LIKE LOWER(?) OR LOWER(p.sku) LIKE LOWER(?))',
      );
      final searchPattern = '%$normalizedSearch%';
      arguments
        ..add(searchPattern)
        ..add(searchPattern);
    }
    if (categoryId != null) {
      conditions.add('p.category_id = ?');
      arguments.add(categoryId);
    }
    if (lowStockOnly) {
      conditions.add('p.quantity < ?');
      arguments.add(lowStockThreshold);
    }
    return _ProductFilters(
      sql: 'WHERE ${conditions.join(' AND ')}',
      arguments: arguments,
    );
  }

  static const Map<String, String> _sortColumns = {
    'name': 'name COLLATE NOCASE',
    'price': 'price',
    'quantity': 'quantity',
    'created_at': 'created_at',
  };
  static const Set<String> _sortOrders = {'ASC', 'DESC'};
}

class _ProductFilters {
  const _ProductFilters({required this.sql, required this.arguments});

  final String sql;
  final List<Object?> arguments;
}

class ProductRepositoryException implements Exception {
  const ProductRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
