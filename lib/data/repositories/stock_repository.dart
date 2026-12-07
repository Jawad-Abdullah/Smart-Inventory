import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/database/db_helper.dart';

class StockRepository {
  StockRepository({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<StockChangeResult> changeStock({
    required int productId,
    required int userId,
    required int changeAmount,
    required String reason,
  }) async {
    final database = await _databaseProvider();
    return database.transaction((transaction) async {
      final products = await transaction.query(
        'products',
        columns: ['quantity'],
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [productId],
        limit: 1,
      );
      if (products.isEmpty) {
        throw const StockRepositoryException('Product not found');
      }

      final currentQuantity = products.first['quantity'] as int;
      final quantityAfter = currentQuantity + changeAmount;
      if (quantityAfter < 0) {
        throw const StockRepositoryException('Insufficient stock');
      }
      final createdAt = DateTime.now().toIso8601String();
      final updatedCount = await transaction.update(
        'products',
        {
          'quantity': quantityAfter,
          'updated_at': createdAt,
        },
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [productId],
      );
      if (updatedCount != 1) {
        throw const StockRepositoryException('Product not found');
      }

      await transaction.insert(
        'stock_history',
        {
          'product_id': productId,
          'user_id': userId,
          'change_amount': changeAmount,
          'quantity_after': quantityAfter,
          'reason': reason,
          'created_at': createdAt,
        },
      );
      return StockChangeResult(
        quantityBefore: currentQuantity,
        quantityAfter: quantityAfter,
        changeAmount: changeAmount,
      );
    });
  }
}

class StockChangeResult {
  const StockChangeResult({
    required this.quantityBefore,
    required this.quantityAfter,
    required this.changeAmount,
  });

  final int quantityBefore;
  final int quantityAfter;
  final int changeAmount;

  bool get isLowStock => quantityAfter < lowStockThreshold;
  bool get isOutOfStock => quantityAfter == 0;
  bool get becameLowStock =>
      quantityBefore >= lowStockThreshold && isLowStock;
}

class StockRepositoryException implements Exception {
  const StockRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
