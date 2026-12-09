import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/data/repositories/product_repository.dart';
import 'package:smart_inventory/data/repositories/stock_history_repository.dart';

class ExportService {
  ExportService({
    ProductRepository? productRepository,
    StockHistoryRepository? historyRepository,
    Future<Directory> Function()? directoryProvider,
    Future<ShareResult> Function(List<XFile> files, {String? subject})? share,
  })  : _productRepository = productRepository ?? ProductRepository(),
        _historyRepository = historyRepository ?? StockHistoryRepository(),
        _directoryProvider = directoryProvider ?? getTemporaryDirectory,
        _share = share ?? Share.shareXFiles;

  final ProductRepository _productRepository;
  final StockHistoryRepository _historyRepository;
  final Future<Directory> Function() _directoryProvider;
  final Future<ShareResult> Function(List<XFile> files, {String? subject})
      _share;

  static const List<String> inventoryHeaders = [
    'id',
    'name',
    'sku',
    'category',
    'quantity',
    'price',
    'stock_value',
    'status',
  ];

  static const List<String> historyHeaders = [
    'date',
    'product',
    'user',
    'change',
    'quantity_after',
    'reason',
  ];

  static String encodeCsv(List<List<Object?>> rows) {
    return const ListToCsvConverter().convert(rows);
  }

  Future<void> exportInventory() async {
    final products = await _productRepository.getAll();
    final rows = <List<Object?>>[
      inventoryHeaders,
      ...products.map(_inventoryRow),
    ];
    await _writeAndShare('inventory_report.csv', encodeCsv(rows));
  }

  Future<void> exportHistory() async {
    final history = await _getAllHistory();
    final rows = <List<Object?>>[
      historyHeaders,
      ...history.map(_historyRow),
    ];
    await _writeAndShare('stock_history.csv', encodeCsv(rows));
  }

  List<Object?> _inventoryRow(Product product) {
    final quantity = product.quantity;
    final status = quantity == 0
        ? 'Out of Stock'
        : quantity < lowStockThreshold
            ? 'Low Stock'
            : 'In Stock';
    return [
      product.id,
      product.name,
      product.sku,
      product.categoryName ?? '',
      quantity,
      product.price,
      quantity * product.price,
      status,
    ];
  }

  List<Object?> _historyRow(StockHistory history) {
    return [
      history.createdAt,
      history.productName ?? '',
      history.userName ?? '',
      history.changeAmount,
      history.quantityAfter,
      history.reason,
    ];
  }

  Future<List<StockHistory>> _getAllHistory() async {
    const pageSize = 500;
    final allHistory = <StockHistory>[];
    var offset = 0;
    while (true) {
      final page = await _historyRepository.getHistory(
        limit: pageSize,
        offset: offset,
      );
      allHistory.addAll(page);
      if (page.length < pageSize) {
        return allHistory;
      }
      offset += pageSize;
    }
  }

  Future<void> _writeAndShare(String filename, String contents) async {
    final directory = await _directoryProvider();
    final file = File('${directory.path}${Platform.pathSeparator}$filename');
    await file.writeAsString(contents, flush: true);
    await _share(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: filename,
    );
  }
}
