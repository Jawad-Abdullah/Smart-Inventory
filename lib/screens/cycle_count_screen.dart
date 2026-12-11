import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/services/stock_service.dart';

class CycleCountScreen extends StatefulWidget {
  const CycleCountScreen({super.key});

  @override
  State<CycleCountScreen> createState() => _CycleCountScreenState();
}

class _CycleCountScreenState extends State<CycleCountScreen> {
  final _countController = TextEditingController();
  List<Product> _products = const [];
  final Set<int> _countedIds = {};
  int? _selectedProductId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final products = await context.read<ProductProvider>().getAllProducts();
      if (!mounted) {
        return;
      }
      setState(() {
        _products = products;
        if (!_products.any((product) => product.id == _selectedProductId)) {
          _selectedProductId =
              _products.isEmpty ? null : _products.first.id;
        }
        _loading = false;
      });
      _updateCountInput();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Unable to load inventory: $error';
          _loading = false;
        });
      }
    }
  }

  Product? get _selectedProduct {
    for (final product in _products) {
      if (product.id == _selectedProductId) {
        return product;
      }
    }
    return null;
  }

  void _updateCountInput() {
    final product = _selectedProduct;
    _countController.text = product == null ? '' : '${product.quantity}';
  }

  Future<void> _confirmCount() async {
    if (_saving) {
      return;
    }
    final product = _selectedProduct;
    final actualQuantity = int.tryParse(_countController.text.trim());
    if (product?.id == null || actualQuantity == null || actualQuantity < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid counted quantity')),
      );
      return;
    }
    final variance = actualQuantity - product!.quantity;
    if (variance == 0) {
      setState(() => _countedIds.add(product.id!));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Count confirmed; no adjustment needed')),
      );
      return;
    }

    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your account could not be found')),
      );
      return;
    }
    setState(() => _saving = true);
    final stockProvider = context.read<StockProvider>();
    final result = await stockProvider.changeStock(
      productId: product.id!,
      type: variance > 0 ? StockChangeType.inStock : StockChangeType.outStock,
      amount: variance.abs(),
      reason: 'Cycle count adjustment: expected ${product.quantity}, '
          'counted $actualQuantity',
      userId: userId,
    );
    if (!mounted) {
      return;
    }
    if (result == null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(stockProvider.error ?? 'Unable to adjust stock'),
        ),
      );
      return;
    }

    setState(() => _countedIds.add(product.id!));
    await Future.wait([
      context.read<DashboardProvider>().refresh(),
      context.read<ProductProvider>().loadProducts(),
      _loadProducts(),
    ]);
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
      _countController.text = '$actualQuantity';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Count confirmed; stock adjusted by $variance')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = _selectedProduct;
    final variance =
        int.tryParse(_countController.text.trim()) != null && product != null
            ? int.parse(_countController.text.trim()) - product.quantity
            : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Cycle count')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _loadProducts,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : _products.isEmpty
                  ? const Center(child: Text('No inventory to count yet.'))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      children: [
                        Text(
                          'Verify on-hand stock',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Compare a physical count with the current quantity. '
                          'Confirmed variances are recorded as stock activity.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 18),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Count progress',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    Text(
                                      '${_countedIds.length} / '
                                      '${_products.length}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                LinearProgressIndicator(
                                  value: _products.isEmpty
                                      ? 0
                                      : _countedIds.length / _products.length,
                                  minHeight: 7,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                DropdownButtonFormField<int>(
                                  key: const ValueKey('cycle-count-product'),
                                  value: _selectedProductId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Inventory item',
                                  ),
                                  items: _products
                                      .where((item) => item.id != null)
                                      .map(
                                        (item) => DropdownMenuItem<int>(
                                          value: item.id,
                                          child: Text(
                                            '${item.name} · ${item.sku}',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(growable: false),
                                  onChanged: _saving
                                      ? null
                                      : (value) {
                                          setState(
                                            () => _selectedProductId = value,
                                          );
                                          _updateCountInput();
                                        },
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _CountValue(
                                        label: 'Expected',
                                        value: '${product?.quantity ?? 0}',
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextField(
                                        key: const ValueKey('cycle-count-value'),
                                        controller: _countController,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        decoration: const InputDecoration(
                                          labelText: 'Counted',
                                          suffixText: 'units',
                                        ),
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ),
                                  ],
                                ),
                                if (variance != null && variance != 0) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppTheme.warning.withAlpha(20),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.warning_amber_rounded,
                                          color: AppTheme.warning,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Variance: ${variance > 0 ? '+' : ''}'
                                            '$variance units',
                                            style: const TextStyle(
                                              color: AppTheme.text,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          key: const ValueKey('cycle-count-submit'),
                          onPressed: _saving ? null : _confirmCount,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline),
                          label: Text(
                            _saving ? 'Saving count...' : 'Confirm count',
                          ),
                        ),
                      ],
                    ),
    );
  }
}

class _CountValue extends StatelessWidget {
  const _CountValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: Text(
        value,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }
}
