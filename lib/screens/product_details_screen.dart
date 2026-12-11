import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/data/repositories/stock_history_repository.dart';
import 'package:smart_inventory/data/repositories/stock_repository.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/screens/product_form_screen.dart';
import 'package:smart_inventory/services/local_notification_service.dart';
import 'package:smart_inventory/services/stock_service.dart';
import 'package:smart_inventory/widgets/confirm_dialog.dart';
import 'package:smart_inventory/widgets/error_view.dart';
import 'package:smart_inventory/widgets/loading_view.dart';
import 'package:smart_inventory/widgets/status_badge.dart';
import 'package:smart_inventory/widgets/stock_change_dialog.dart';
import 'package:smart_inventory/widgets/stock_history_tile.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({required this.productId, super.key});

  final int productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Future<Product?> _productFuture;
  late Future<List<StockHistory>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _productFuture = context.read<ProductProvider>().getById(widget.productId);
    _historyFuture = _loadProductHistory();
  }

  Future<List<StockHistory>> _loadProductHistory() {
    return StockHistoryRepository().getHistory(
      productId: widget.productId,
      limit: 10,
    );
  }

  Future<void> _reload() async {
    setState(() {
      _productFuture =
          context.read<ProductProvider>().getById(widget.productId);
      _historyFuture = _loadProductHistory();
    });
    await _productFuture;
  }

  Future<void> _changeStock(Product product, StockChangeType type) async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    final productId = product.id;
    if (userId == null || productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User or product is unavailable')),
      );
      return;
    }

    final result = await showDialog<StockChangeResult>(
      context: context,
      builder: (_) => StockChangeDialog(
        productId: productId,
        productName: product.name,
        userId: userId,
        type: type,
      ),
    );
    if (result == null || !mounted) {
      return;
    }

    await _reload();
    if (!mounted) {
      return;
    }

    final isStockOut = type == StockChangeType.outStock;
    var message = isStockOut ? 'Stock decreased' : 'Stock increased';
    if (isStockOut && result.isLowStock) {
      message = result.isOutOfStock
          ? 'Out of stock: ${product.name}'
          : 'Low stock warning: ${product.name} has '
              '${result.quantityAfter} remaining';
      if (result.becameLowStock) {
        try {
          final notified =
              await LocalNotificationService.instance.showLowStock(
            productId: productId,
            productName: product.name,
            quantity: result.quantityAfter,
          );
          if (!notified) {
            message = '$message. Notification permission is disabled';
          }
        } catch (error) {
          message = '$message. Notification failed: $error';
        }
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _viewAllHistory() async {
    await context
        .read<HistoryProvider>()
        .openProductHistory(widget.productId);
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _edit(Product product) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );
    if (mounted) {
      await _reload();
    }
  }

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDialog(
        title: 'Delete product?',
        message: 'Delete "${product.name}"? This can’t be undone.',
        confirmLabel: 'Delete',
        onConfirm: () {},
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final id = product.id;
    if (id == null) {
      return;
    }
    final provider = context.read<ProductProvider>();
    final deleted = await provider.delete(id);
    if (!mounted) {
      return;
    }
    if (deleted) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'Unable to delete product'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return Scaffold(
      appBar: AppBar(title: const Text('Product details')),
      body: FutureBuilder<Product?>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView(message: 'Loading product...');
          }
          final product = snapshot.data;
          if (snapshot.hasError || product == null) {
            final error = context.read<ProductProvider>().error;
            return ErrorView(
              message: error ?? 'Product not found',
              onRetry: _reload,
            );
          }
          return _buildDetails(product, isAdmin);
        },
      ),
    );
  }

  Widget _buildDetails(Product product, bool isAdmin) {
    final theme = Theme.of(context);
    final stockLoading = context.watch<StockProvider>().loading;
    final stockColor = product.quantity == 0
        ? AppTheme.danger
        : product.isLowStock
            ? AppTheme.warning
            : AppTheme.primary;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Container(
          height: 184,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withAlpha(20),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              Center(
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 78,
                  color: theme.colorScheme.primary.withAlpha(180),
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: StatusBadge(
                  text: product.quantity == 0
                      ? 'Out of stock'
                      : product.isLowStock
                          ? 'Needs reorder'
                          : 'In stock',
                  color: stockColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(product.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'SKU  ${product.sku}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Inventory status', style: theme.textTheme.titleMedium),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        '${product.quantity}',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: stockColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      'Reorder at $lowStockThreshold units',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (product.quantity / (lowStockThreshold * 4))
                      .clamp(0, 1)
                      .toDouble(),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: stockColor,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
                const SizedBox(height: 8),
                Text(
                  product.isLowStock
                      ? product.quantity == 0
                          ? 'This item is out of stock'
                          : 'Stock is below the reorder threshold'
                      : 'Stock level is healthy',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: stockColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Item information', style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        _DetailRow(
          label: 'Category',
          value: product.categoryName ?? 'Uncategorized',
        ),
        _DetailRow(
          label: 'Price',
          value: '$currencyCode ${product.price.toStringAsFixed(2)}',
        ),
        _DetailRow(label: 'Created', value: _formatDate(product.createdAt)),
        _DetailRow(
          label: 'Last updated',
          value: _formatDate(product.updatedAt),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('stock-in-button'),
                onPressed: stockLoading
                    ? null
                    : () => _changeStock(product, StockChangeType.inStock),
                icon: const Icon(Icons.add),
                label: const Text('Stock In'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('stock-out-button'),
                onPressed: stockLoading
                    ? null
                    : () => _changeStock(product, StockChangeType.outStock),
                icon: const Icon(Icons.remove),
                label: const Text('Stock Out'),
              ),
            ),
          ],
        ),
        if (isAdmin) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => _edit(product),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit product'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _delete(product),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete product'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent stock history',
                style: theme.textTheme.titleLarge,
              ),
            ),
            TextButton(
              key: const ValueKey('view-all-product-history'),
              onPressed: _viewAllHistory,
              child: const Text('View all'),
            ),
          ],
        ),
        FutureBuilder<List<StockHistory>>(
          future: _historyFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return ListTile(
                title: const Text('Unable to load stock history'),
                trailing: IconButton(
                  tooltip: 'Retry',
                  onPressed: () {
                    setState(() => _historyFuture = _loadProductHistory());
                  },
                  icon: const Icon(Icons.refresh),
                ),
              );
            }
            final entries = snapshot.data ?? const <StockHistory>[];
            if (entries.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No stock changes recorded yet'),
              );
            }
            return Column(
              children: entries
                  .map(
                    (entry) => StockHistoryTile(
                      key: ValueKey<String>('product-history-${entry.id}'),
                      history: entry,
                    ),
                  )
                  .toList(growable: false),
            );
          },
        ),
      ],
    );
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) {
      return value;
    }
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
