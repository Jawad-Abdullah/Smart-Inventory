import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/services/export_service.dart';
import 'package:smart_inventory/widgets/admin_only.dart';
import 'package:smart_inventory/widgets/empty_view.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => ReportsScreenState();
}

class ReportsScreenState extends State<ReportsScreen> {
  static const _periods = [7, 30, 90];
  int _days = 30;
  List<Product> _products = const [];
  List<StockHistory> _history = const [];
  bool _loading = true;
  String? _error;
  String? _exporting;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> refresh() => _load();

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    final dashboardProvider = context.read<DashboardProvider>();
    final now = DateTime.now();
    final endDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    final startDate = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: _days - 1));
    try {
      final productsFuture =
          context.read<ProductProvider>().getAllProducts();
      final historyFuture = context.read<HistoryProvider>().getHistoryForReport(
            fromDate: startDate,
            toDate: endDate,
          );
      final results = await Future.wait([
        productsFuture,
        historyFuture,
      ]);
      await dashboardProvider.refresh();
      if (!mounted || requestId != _requestId) {
        return;
      }
      setState(() {
        _products = results[0] as List<Product>;
        _history = results[1] as List<StockHistory>;
        _loading = false;
      });
    } catch (error) {
      if (mounted && requestId == _requestId) {
        setState(() {
          _error = 'Unable to load reports: $error';
          _loading = false;
        });
      }
    }
  }

  Future<void> _export({
    required String label,
    required Future<void> Function(ExportService service) action,
  }) async {
    setState(() => _exporting = label);
    try {
      await action(ExportService());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label CSV ready to share')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to export $label: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _products.isEmpty && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final categoryTotals = _categoryTotals(_products);
    final movers = _topMovers(_history);
    final totalValue = _products.fold<double>(
      0,
      (total, product) => total + product.quantity * product.price,
    );
    final totalUnits = _products.fold<int>(
      0,
      (total, product) => total + product.quantity,
    );
    final colorScheme = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'Inventory insights',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Stock value and movement from your saved inventory.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: _periods
                .map(
                  (days) => ChoiceChip(
                    label: Text('${days}D'),
                    selected: _days == days,
                    onSelected: _days == days
                        ? null
                        : (_) {
                            setState(() => _days = days);
                            _load();
                          },
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 12),
          if (_error != null)
            Card(
              child: ListTile(
                leading: Icon(Icons.error_outline, color: colorScheme.error),
                title: Text(_error!),
                trailing: IconButton(
                  tooltip: 'Retry',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _ReportMetric(
                  label: 'Inventory value',
                  value: '$currencyCode ${_formatMoney(totalValue)}',
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetric(
                  label: 'Units on hand',
                  value: _formatInteger(totalUnits),
                  icon: Icons.inventory_2_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'Valuation by category',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if (categoryTotals.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: EmptyView(
                  icon: Icons.category_outlined,
                  message: 'No inventory categories to report',
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var index = 0; index < categoryTotals.length; index++)
                    _CategoryValuationRow(
                      category: categoryTotals[index],
                      isLast: index == categoryTotals.length - 1,
                      totalValue: totalValue,
                    ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          Text(
            'Top movers · $_days days',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if (movers.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: EmptyView(
                  icon: Icons.swap_vert,
                  message: 'No stock movements in this period',
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final mover in movers)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: _MoverBar(
                          mover: mover,
                          maxUnits: movers.first.unitsMoved,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 22),
          AdminOnly(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Export reports',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _exporting == null
                      ? () => _export(
                            label: 'inventory',
                            action: (service) => service.exportInventory(),
                          )
                      : null,
                  icon: _exporting == 'inventory'
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.table_view_outlined),
                  label: const Text('Export inventory CSV'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _exporting == null
                      ? () => _export(
                            label: 'history',
                            action: (service) => service.exportHistory(),
                          )
                      : null,
                  icon: _exporting == 'history'
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined),
                  label: const Text('Export stock history CSV'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<_CategoryTotal> _categoryTotals(List<Product> products) {
    final totals = <String, _CategoryTotal>{};
    for (final product in products) {
      final name = product.categoryName ?? 'Uncategorized';
      final current = totals[name] ??
          _CategoryTotal(name: name, productCount: 0, units: 0, value: 0);
      totals[name] = _CategoryTotal(
        name: name,
        productCount: current.productCount + 1,
        units: current.units + product.quantity,
        value: current.value + product.quantity * product.price,
      );
    }
    final result = totals.values.toList()
      ..sort((first, second) => second.value.compareTo(first.value));
    return result;
  }

  List<_ProductMover> _topMovers(List<StockHistory> history) {
    final totals = <String, int>{};
    for (final entry in history) {
      final name = entry.productName ?? 'Unknown product';
      totals[name] = (totals[name] ?? 0) + entry.changeAmount.abs();
    }
    final result = totals.entries
        .map((entry) => _ProductMover(name: entry.key, unitsMoved: entry.value))
        .toList()
      ..sort((first, second) => second.unitsMoved.compareTo(first.unitsMoved));
    return result.take(5).toList(growable: false);
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 12),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _CategoryTotal {
  const _CategoryTotal({
    required this.name,
    required this.productCount,
    required this.units,
    required this.value,
  });

  final String name;
  final int productCount;
  final int units;
  final double value;
}

class _CategoryValuationRow extends StatelessWidget {
  const _CategoryValuationRow({
    required this.category,
    required this.isLast,
    required this.totalValue,
  });

  final _CategoryTotal category;
  final bool isLast;
  final double totalValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  category.name,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              Text(
                '$currencyCode ${_formatMoney(category.value)}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${category.productCount} SKUs · '
                  '${_formatInteger(category.units)} units',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                totalValue == 0
                    ? '0%'
                    : '${(category.value / totalValue * 100).round()}%',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: totalValue == 0 ? 0 : category.value / totalValue,
            minHeight: 5,
            borderRadius: BorderRadius.circular(5),
          ),
          if (!isLast) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _ProductMover {
  const _ProductMover({required this.name, required this.unitsMoved});

  final String name;
  final int unitsMoved;
}

class _MoverBar extends StatelessWidget {
  const _MoverBar({required this.mover, required this.maxUnits});

  final _ProductMover mover;
  final int maxUnits;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            mover.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: LinearProgressIndicator(
            value: maxUnits == 0 ? 0 : mover.unitsMoved / maxUnits,
            minHeight: 7,
            borderRadius: BorderRadius.circular(7),
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 44,
          child: Text(
            '${mover.unitsMoved}',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
  }
}

String _formatInteger(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

String _formatMoney(double value) => value.toStringAsFixed(2);
