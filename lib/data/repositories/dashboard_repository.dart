import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/stock_history.dart';

class DashboardRepository {
  DashboardRepository({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<DashboardData> getDashboardData() async {
    final database = await _databaseProvider();
    return database.transaction((transaction) async {
      final aggregateRows = await transaction.rawQuery(
        '''
        SELECT COUNT(*) AS total_products,
          COALESCE(SUM(quantity), 0) AS total_stock_quantity,
          COALESCE(SUM(quantity * price), 0) AS total_stock_value,
          COALESCE(SUM(CASE WHEN quantity < ? THEN 1 ELSE 0 END), 0)
            AS low_stock_count,
          COALESCE(SUM(CASE WHEN quantity = 0 THEN 1 ELSE 0 END), 0)
            AS out_of_stock_count
        FROM products
        WHERE is_deleted = 0
        ''',
        [lowStockThreshold],
      );
      final aggregate = aggregateRows.single;
      final categoryRows = await transaction.rawQuery(
        '''
        SELECT c.name AS category_name, COUNT(p.id) AS product_count
        FROM categories c
        LEFT JOIN products p
          ON p.category_id = c.id AND p.is_deleted = 0
        GROUP BY c.id, c.name
        ORDER BY product_count DESC, c.name COLLATE NOCASE ASC
        ''',
      );
      final lowStockRows = await transaction.rawQuery(
        '''
        SELECT p.id, p.name, p.sku, p.quantity, p.price, p.category_id,
          p.is_deleted, p.created_at, p.updated_at,
          c.name AS category_name
        FROM products p
        INNER JOIN categories c ON c.id = p.category_id
        WHERE p.is_deleted = 0 AND p.quantity < ?
        ORDER BY p.quantity ASC, p.name COLLATE NOCASE ASC, p.id ASC
        LIMIT ?
        ''',
        [lowStockThreshold, _lowStockLimit],
      );
      final activityRows = await transaction.rawQuery(
        '''
        SELECT h.id, h.product_id, h.user_id, h.change_amount,
          h.quantity_after, h.reason, h.created_at,
          p.name AS product_name, u.name AS user_name
        FROM stock_history h
        INNER JOIN products p ON p.id = h.product_id
        INNER JOIN users u ON u.id = h.user_id
        ORDER BY h.created_at DESC, h.id DESC
        LIMIT ?
        ''',
        [_recentActivityLimit],
      );

      return DashboardData(
        totalProducts: aggregate['total_products'] as int,
        totalStockQuantity: aggregate['total_stock_quantity'] as int,
        totalStockValue: (aggregate['total_stock_value'] as num).toDouble(),
        lowStockCount: aggregate['low_stock_count'] as int,
        outOfStockCount: aggregate['out_of_stock_count'] as int,
        lowStockItems:
            lowStockRows.map(Product.fromMap).toList(growable: false),
        categoryBreakdown: categoryRows
            .map(
              (row) => CategoryBreakdown(
                categoryName: row['category_name'] as String,
                productCount: row['product_count'] as int,
              ),
            )
            .toList(growable: false),
        recentActivity:
            activityRows.map(StockHistory.fromMap).toList(growable: false),
      );
    });
  }

  static const int _lowStockLimit = 5;
  static const int _recentActivityLimit = 10;
}

class DashboardData {
  const DashboardData({
    required this.totalProducts,
    required this.totalStockQuantity,
    required this.totalStockValue,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.lowStockItems,
    required this.categoryBreakdown,
    required this.recentActivity,
  });

  final int totalProducts;
  final int totalStockQuantity;
  final double totalStockValue;
  final int lowStockCount;
  final int outOfStockCount;
  final List<Product> lowStockItems;
  final List<CategoryBreakdown> categoryBreakdown;
  final List<StockHistory> recentActivity;
}

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.categoryName,
    required this.productCount,
  });

  final String categoryName;
  final int productCount;
}
