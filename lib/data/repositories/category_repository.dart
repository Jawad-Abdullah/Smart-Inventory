import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/models/category.dart';

class CategoryRepository {
  Future<List<Category>> getAll() async {
    final database = await DatabaseHelper.instance.database;
    final rows = await database.rawQuery(
      '''
      SELECT c.id, c.name,
        (SELECT COUNT(*) FROM products p
         WHERE p.category_id = c.id) AS product_count
      FROM categories c
      ORDER BY c.name COLLATE NOCASE ASC
      ''',
    );
    return rows.map(Category.fromMap).toList(growable: false);
  }

  Future<Category?> getById(int id) async {
    final database = await DatabaseHelper.instance.database;
    final rows = await database.query(
      'categories',
      columns: ['id', 'name'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Category.fromMap(rows.first);
  }

  Future<Category?> getByName(String name, {int? excludingId}) async {
    final database = await DatabaseHelper.instance.database;
    final where = excludingId == null
        ? 'name = ? COLLATE NOCASE'
        : 'name = ? COLLATE NOCASE AND id != ?';
    final whereArgs = excludingId == null ? [name] : [name, excludingId];
    final rows = await database.query(
      'categories',
      columns: ['id', 'name'],
      where: where,
      whereArgs: whereArgs,
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Category.fromMap(rows.first);
  }

  Future<int> insert(Category category) async {
    final database = await DatabaseHelper.instance.database;
    return database.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> update(Category category) async {
    final id = category.id;
    if (id == null) {
      throw const CategoryRepositoryException('Category ID is required');
    }
    final database = await DatabaseHelper.instance.database;
    return database.update(
      'categories',
      {'name': category.name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) async {
    final database = await DatabaseHelper.instance.database;
    return database.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> countProductsInCategory(int categoryId) async {
    final database = await DatabaseHelper.instance.database;
    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS product_count FROM products '
      'WHERE category_id = ?',
      [categoryId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }
}

class CategoryRepositoryException implements Exception {
  const CategoryRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
