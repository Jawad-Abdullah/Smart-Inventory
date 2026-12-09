import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/data/repositories/product_repository.dart';
import 'package:smart_inventory/data/repositories/stock_history_repository.dart';
import 'package:smart_inventory/services/export_service.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('inventory-export-test-');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('CSV encoding escapes commas, quotes, and embedded newlines', () {
    final csv = ExportService.encodeCsv([
      ['id', 'name'],
      [1, 'Widget, "large"\nbox'],
    ]);

    expect(csv, 'id,name\r\n1,"Widget, ""large""\nbox"');
  });

  test('inventory export writes a report and shares the CSV file', () async {
    String? sharedContents;
    final service = ExportService(
      productRepository: _FakeProductRepository(),
      historyRepository: _FakeHistoryRepository(),
      directoryProvider: () async => directory,
      share: (files, {subject}) async {
        final file = files.single;
        sharedContents = await File(file.path).readAsString();
        return const ShareResult('shared', ShareResultStatus.success);
      },
    );

    await service.exportInventory();

    expect(
      sharedContents,
      'id,name,sku,category,quantity,price,stock_value,status\r\n'
      '9,"Demo, ""quoted""",SKU-9,Tools,2,12.5,25.0,Low Stock',
    );
    expect(
      File('${directory.path}${Platform.pathSeparator}inventory_report.csv')
          .existsSync(),
      isTrue,
    );
  });

  test('history export includes product and user names', () async {
    String? sharedContents;
    final service = ExportService(
      productRepository: _FakeProductRepository(),
      historyRepository: _FakeHistoryRepository(),
      directoryProvider: () async => directory,
      share: (files, {subject}) async {
        sharedContents = await File(files.single.path).readAsString();
        return const ShareResult('shared', ShareResultStatus.success);
      },
    );

    await service.exportHistory();

    expect(
      sharedContents,
      'date,product,user,change,quantity_after,reason\r\n'
      '2025-01-02T03:04:05,Demo,Alex,-1,2,"Count, corrected"',
    );
  });
}

class _FakeProductRepository extends ProductRepository {
  @override
  Future<List<Product>> getAll() async => const [
        Product(
          id: 9,
          name: 'Demo, "quoted"',
          sku: 'SKU-9',
          quantity: 2,
          price: 12.5,
          categoryId: 1,
          categoryName: 'Tools',
          createdAt: '2025-01-01',
          updatedAt: '2025-01-01',
        ),
      ];
}

class _FakeHistoryRepository extends StockHistoryRepository {
  @override
  Future<List<StockHistory>> getHistory({
    int? productId,
    int? userId,
    String? search,
    DateTime? fromDate,
    DateTime? toDate,
    int limit = 10,
    int offset = 0,
  }) async =>
      offset == 0
          ? const [
              StockHistory(
                id: 1,
                productId: 9,
                userId: 1,
                changeAmount: -1,
                quantityAfter: 2,
                reason: 'Count, corrected',
                createdAt: '2025-01-02T03:04:05',
                productName: 'Demo',
                userName: 'Alex',
              ),
            ]
          : const [];
}
