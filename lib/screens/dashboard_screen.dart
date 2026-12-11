import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/data/repositories/dashboard_repository.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/screens/product_details_screen.dart';
import 'package:smart_inventory/services/export_service.dart';
import 'package:smart_inventory/widgets/admin_only.dart';
import 'package:smart_inventory/widgets/empty_view.dart';
import 'package:smart_inventory/widgets/error_view.dart';
import 'package:smart_inventory/widgets/loading_view.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.onShowLowStock,
    required this.onReceiveInventory,
    required this.onCycleCount,
    required this.onShowReports,
    super.key,
  });

  final VoidCallback onShowLowStock;
  final VoidCallback onReceiveInventory;
  final VoidCallback onCycleCount;
  final VoidCallback onShowReports;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _exporting;

  Future<void> _export({
    required String label,
    required Future<void> Function(ExportService service) action,
  }) async {
    setState(() => _exporting = label);
    try {
      await action(ExportService());
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label CSV ready to share')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to export $label: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _exporting = null);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DashboardProvider>().refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Selector<DashboardProvider,
        ({DashboardData? data, bool loading, String? error})>(
      selector: (_, provider) => (
        data: provider.data,
        loading: provider.loading,
        error: provider.error,
      ),
      builder: (context, state, _) {
        if (state.data == null && state.loading) {
          return const LoadingView(message: 'Loading dashboard...');
        }
        if (state.data == null && state.error != null) {
          return ErrorView(
            message: state.error!,
            onRetry: context.read<DashboardProvider>().refresh,
          );
        }
        final data = state.data;
        if (data == null) {
          return ErrorView(
            message: 'Dashboard data is unavailable.',
            onRetry: context.read<DashboardProvider>().refresh,
          );
        }

        return Column(
          children: [
            if (state.loading) const LinearProgressIndicator(),
            if (state.error != null)
              MaterialBanner(
                content: Text(state.error!),
                actions: [
                  TextButton(
                    onPressed: context.read<DashboardProvider>().refresh,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: context.read<DashboardProvider>().refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Text(
                      'Warehouse overview',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _SummaryGrid(
                        data: data, onLowStockTap: widget.onShowLowStock),
                    const SizedBox(height: 10),
                    Text(
                      'On hand · ${_formatInteger(data.totalStockQuantity)} '
                      'units',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 24),
                    const _SectionHeading(title: 'Quick actions'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _QuickAction(
                          title: 'Receive stock',
                          icon: Icons.move_to_inbox_outlined,
                          onTap: widget.onReceiveInventory,
                        ),
                        _QuickAction(
                          title: 'Cycle count',
                          icon: Icons.fact_check_outlined,
                          onTap: widget.onCycleCount,
                        ),
                        _QuickAction(
                          title: 'View reports',
                          icon: Icons.insights_outlined,
                          onTap: widget.onShowReports,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AdminOnly(
                      child: _ExportActions(
                        exporting: _exporting,
                        onExportInventory: () => _export(
                          label: 'inventory',
                          action: (service) => service.exportInventory(),
                        ),
                        onExportHistory: () => _export(
                          label: 'history',
                          action: (service) => service.exportHistory(),
                        ),
                      ),
                    ),
                    if (data.totalProducts == 0) ...[
                      const SizedBox(height: 12),
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: EmptyView(
                            icon: Icons.inventory_2_outlined,
                            message: 'No products yet. Add products to see '
                                'your inventory statistics here.',
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _SectionHeading(
                      title: 'Low stock items',
                      trailing: data.lowStockCount > 0
                          ? TextButton(
                              onPressed: widget.onShowLowStock,
                              child: const Text('View all'),
                            )
                          : null,
                    ),
                    if (data.lowStockItems.isEmpty)
                      const _InlineEmpty(message: 'No low stock items')
                    else
                      ...data.lowStockItems.map(
                        (product) => _LowStockTile(
                          product: product,
                          onTap: () => _openProduct(product),
                        ),
                      ),
                    const SizedBox(height: 24),
                    const _SectionHeading(title: 'Category breakdown'),
                    if (data.categoryBreakdown.isEmpty)
                      const _InlineEmpty(message: 'No categories available')
                    else
                      _CategoryBars(categories: data.categoryBreakdown),
                    const SizedBox(height: 24),
                    const _SectionHeading(title: 'Recent activity'),
                    if (data.recentActivity.isEmpty)
                      const _InlineEmpty(message: 'No recent stock activity')
                    else
                      ...data.recentActivity.map(
                        (activity) => _ActivityTile(activity: activity),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openProduct(Product product) async {
    final id = product.id;
    if (id == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailsScreen(productId: id),
      ),
    );
    if (mounted) {
      await context.read<DashboardProvider>().refresh();
    }
  }
}

class _ExportActions extends StatelessWidget {
  const _ExportActions({
    required this.exporting,
    required this.onExportInventory,
    required this.onExportHistory,
  });

  final String? exporting;
  final VoidCallback onExportInventory;
  final VoidCallback onExportHistory;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Export data',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: exporting == null ? onExportInventory : null,
              icon: exporting == 'inventory'
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.inventory_2_outlined),
              label: const Text('Export inventory'),
            ),
            OutlinedButton.icon(
              onPressed: exporting == null ? onExportHistory : null,
              icon: exporting == 'history'
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.history),
              label: const Text('Export history'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.data,
    required this.onLowStockTap,
  });

  final DashboardData data;
  final VoidCallback onLowStockTap;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryCard(
        title: 'Total SKUs',
        value: _formatInteger(data.totalProducts),
        icon: Icons.inventory_2_outlined,
        color: Theme.of(context).colorScheme.primary,
      ),
      _SummaryCard(
        title: 'Inventory value',
        value: '$currencyCode ${_formatMoney(data.totalStockValue)}',
        icon: Icons.account_balance_wallet_outlined,
        color: Theme.of(context).colorScheme.primary,
      ),
      _SummaryCard(
        title: 'Low Stock',
        value: _formatInteger(data.lowStockCount),
        icon: Icons.warning_amber_rounded,
        color: Theme.of(context).colorScheme.tertiary,
        onTap: onLowStockTap,
      ),
      _SummaryCard(
        title: 'Out of Stock',
        value: _formatInteger(data.outOfStockCount),
        icon: Icons.remove_shopping_cart_outlined,
        color: Theme.of(context).colorScheme.error,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 2;
        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: constraints.maxWidth >= 600 ? 1.9 : 1.5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: cards,
        );
      },
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width - 52) / 2,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(icon, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withAlpha(24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _LowStockTile extends StatelessWidget {
  const _LowStockTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: colorScheme.tertiary.withAlpha(24),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.inventory_2_outlined, color: colorScheme.tertiary),
        ),
        title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(product.sku),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: (product.quantity / lowStockThreshold).clamp(0, 1),
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
              color: colorScheme.tertiary,
              backgroundColor: colorScheme.surfaceContainerHighest,
            ),
          ],
        ),
        trailing: Text(
          '${product.quantity} left',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colorScheme.tertiary,
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
    );
  }
}

class _CategoryBars extends StatelessWidget {
  const _CategoryBars({required this.categories});

  final List<CategoryBreakdown> categories;

  @override
  Widget build(BuildContext context) {
    final maxCount = categories.fold<int>(
      0,
      (maximum, category) =>
          category.productCount > maximum ? category.productCount : maximum,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: categories
              .map(
                (category) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          category.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: maxCount == 0
                              ? 0
                              : category.productCount / maxCount,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${category.productCount}',
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity});

  final StockHistory activity;

  @override
  Widget build(BuildContext context) {
    final isStockIn = activity.changeAmount > 0;
    final color = isStockIn
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.error;
    return Card(
      child: ListTile(
        leading: Icon(
          isStockIn ? Icons.south_west : Icons.north_east,
          color: color,
        ),
        title: Text(
          activity.productName ?? 'Unknown product',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${activity.userName ?? 'Unknown user'} · '
          '${_formatDateTime(activity.createdAt)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          '${isStockIn ? '+' : ''}${activity.changeAmount}',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: EmptyView(
        icon: Icons.inbox_outlined,
        message: message,
      ),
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

String _formatMoney(double value) {
  final fixed = value.toStringAsFixed(2).split('.');
  return '${_formatInteger(int.parse(fixed[0]))}.${fixed[1]}';
}

String _formatDateTime(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) {
    return value;
  }
  final local = date.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}
