import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/screens/product_form_screen.dart';
import 'package:smart_inventory/services/stock_service.dart';
import 'package:smart_inventory/widgets/confirm_dialog.dart';
import 'package:smart_inventory/widgets/error_view.dart';
import 'package:smart_inventory/widgets/loading_view.dart';
import 'package:smart_inventory/widgets/status_badge.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({required this.productId, super.key});

  final int productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Future<Product?> _productFuture;

  @override
  void initState() {
    super.initState();
    _productFuture = context.read<ProductProvider>().getById(widget.productId);
  }

  Future<void> _reload() async {
    setState(() {
      _productFuture =
          context.read<ProductProvider>().getById(widget.productId);
    });
    await _productFuture;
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

  Future<void> _debugStockIn(Product product) async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    final productId = product.id;
    if (userId == null || productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User or product is unavailable')),
      );
      return;
    }

    final stockProvider = context.read<StockProvider>();
    final updated = await stockProvider.changeStock(
      productId: productId,
      type: StockChangeType.inStock,
      amount: 1,
      reason: 'debug test',
      userId: userId,
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated
              ? 'Stock increased by 1'
              : stockProvider.error ?? 'Unable to update stock',
        ),
      ),
    );
    if (updated) {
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
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                product.name,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            if (product.isLowStock)
              StatusBadge(
                text: 'Low stock',
                color: theme.colorScheme.error,
              ),
          ],
        ),
        if (product.isLowStock) ...[
          const SizedBox(height: 16),
          Material(
            color: theme.colorScheme.errorContainer,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Low stock: only ${product.quantity} remaining',
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        _DetailRow(label: 'SKU', value: product.sku),
        _DetailRow(
          label: 'Category',
          value: product.categoryName ?? 'Uncategorized',
        ),
        _DetailRow(
          label: 'Quantity',
          value: '${product.quantity}',
        ),
        _DetailRow(
          label: 'Price',
          value: '$currencyCode ${product.price.toStringAsFixed(2)}',
        ),
        _DetailRow(label: 'Created', value: _formatDate(product.createdAt)),
        _DetailRow(
            label: 'Last updated', value: _formatDate(product.updatedAt)),
        if (isAdmin) ...[
          const SizedBox(height: 24),
          OutlinedButton.icon(
            key: const ValueKey('debug-stock-in'),
            onPressed: stockLoading ? null : () => _debugStockIn(product),
            icon: stockLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add),
            label: const Text('Debug: +1 stock (IN)'),
          ),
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
