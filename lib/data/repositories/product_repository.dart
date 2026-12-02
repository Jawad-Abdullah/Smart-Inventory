import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/models/product.dart';

class ProductRepository {
  Future<int> insert(Product product) async {
    final database = await DatabaseHelper.instance.database;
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
    final database = await DatabaseHelper.instance.database;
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
    final database = await DatabaseHelper.instance.database;
    return database.update(
      'products',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
  }

  Future<Product?> getById(int id) async {
    final database = await DatabaseHelper.instance.database;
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
    final database = await DatabaseHelper.instance.database;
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
    final database = await DatabaseHelper.instance.database;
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
}

class ProductRepositoryException implements Exception {
  const ProductRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
