import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/data/database/db_helper.dart';
import 'package:smart_inventory/data/models/stock_history.dart';

class StockHistoryRepository {
  StockHistoryRepository({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<List<StockHistory>> getHistory({
    int? productId,
    int? userId,
    String? search,
    DateTime? fromDate,
    DateTime? toDate,
    int limit = 10,
    int offset = 0,
  }) async {
    _validatePagination(limit, offset);
    final filters = _buildFilters(
      productId: productId,
      userId: userId,
      search: search,
      fromDate: fromDate,
      toDate: toDate,
    );
    final database = await _databaseProvider();
    final rows = await database.rawQuery(
      '''
      SELECT h.id, h.product_id, h.user_id, h.change_amount,
        h.quantity_after, h.reason, h.created_at,
        p.name AS product_name, u.name AS user_name
      FROM stock_history h
      INNER JOIN products p ON p.id = h.product_id
      INNER JOIN users u ON u.id = h.user_id
      ${filters.sql}
      ORDER BY h.created_at DESC, h.id DESC
      LIMIT ? OFFSET ?
      ''',
      [...filters.arguments, limit, offset],
    );
    return rows.map(StockHistory.fromMap).toList(growable: false);
  }

  Future<int> getHistoryCount({
    int? productId,
    int? userId,
    String? search,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final filters = _buildFilters(
      productId: productId,
      userId: userId,
      search: search,
      fromDate: fromDate,
      toDate: toDate,
    );
    final database = await _databaseProvider();
    final rows = await database.rawQuery(
      '''
      SELECT COUNT(*) AS history_count
      FROM stock_history h
      INNER JOIN products p ON p.id = h.product_id
      ${filters.sql}
      ''',
      filters.arguments,
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  void _validatePagination(int limit, int offset) {
    if (limit <= 0 || offset < 0) {
      throw ArgumentError(
        'Limit must be positive and offset cannot be negative',
      );
    }
  }

  _HistoryFilters _buildFilters({
    int? productId,
    int? userId,
    String? search,
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    final conditions = <String>[];
    final arguments = <Object?>[];
    if (productId != null) {
      conditions.add('h.product_id = ?');
      arguments.add(productId);
    }
    if (userId != null) {
      conditions.add('h.user_id = ?');
      arguments.add(userId);
    }
    final normalizedSearch = search?.trim();
    if (normalizedSearch != null && normalizedSearch.isNotEmpty) {
      conditions.add('LOWER(p.name) LIKE LOWER(?)');
      arguments.add('%$normalizedSearch%');
    }
    if (fromDate != null) {
      conditions.add('h.created_at >= ?');
      arguments.add(fromDate.toIso8601String());
    }
    if (toDate != null) {
      conditions.add('h.created_at <= ?');
      arguments.add(toDate.toIso8601String());
    }
    return _HistoryFilters(
      sql: conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}',
      arguments: arguments,
    );
  }
}

class _HistoryFilters {
  const _HistoryFilters({required this.sql, required this.arguments});

  final String sql;
  final List<Object?> arguments;
}
