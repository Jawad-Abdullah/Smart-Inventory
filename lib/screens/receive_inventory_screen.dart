import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/services/stock_service.dart';

class ReceiveInventoryScreen extends StatefulWidget {
  const ReceiveInventoryScreen({super.key});

  @override
  State<ReceiveInventoryScreen> createState() =>
      _ReceiveInventoryScreenState();
}

class _ReceiveInventoryScreenState extends State<ReceiveInventoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController(text: 'Received delivery');
  List<Product> _products = const [];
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
    _quantityController.dispose();
    _reasonController.dispose();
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
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Unable to load inventory: $error';
          _loading = false;
        });
      }
    }
  }

  Future<void> _receive() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }
    final productId = _selectedProductId;
    final userId = context.read<AuthProvider>().currentUser?.id;
    final quantity = int.tryParse(_quantityController.text.trim());
    if (productId == null || userId == null || quantity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select an item and enter a quantity')),
      );
      return;
    }

    setState(() => _saving = true);
    final stockProvider = context.read<StockProvider>();
    final result = await stockProvider.changeStock(
      productId: productId,
      type: StockChangeType.inStock,
      amount: quantity,
      reason: _reasonController.text.trim(),
      userId: userId,
    );
    if (!mounted) {
      return;
    }
    if (result == null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(stockProvider.error ?? 'Unable to receive inventory'),
        ),
      );
      return;
    }

    _quantityController.clear();
    await Future.wait([
      context.read<DashboardProvider>().refresh(),
      context.read<ProductProvider>().loadProducts(),
      _loadProducts(),
    ]);
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Received $quantity units')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedProduct = _productById(_selectedProductId);
    return Scaffold(
      appBar: AppBar(title: const Text('Receive inventory')),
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
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Add a product before receiving inventory.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                        children: [
                          Text(
                            'Log a delivery',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Choose an existing item and record the units '
                            'received.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 20),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Item',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<int>(
                                    key: const ValueKey('receive-product'),
                                    value: _selectedProductId,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Select inventory item',
                                    ),
                                    items: _products
                                        .where(
                                          (product) => product.id != null,
                                        )
                                        .map(
                                          (product) => DropdownMenuItem<int>(
                                            value: product.id,
                                            child: Text(
                                              '${product.name} · ${product.sku}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(growable: false),
                                    onChanged: _saving
                                        ? null
                                        : (value) => setState(
                                              () =>
                                                  _selectedProductId = value,
                                            ),
                                  ),
                                  if (selectedProduct != null) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.inventory_2_outlined,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${selectedProduct.quantity} units '
                                          'currently on hand',
                                        ),
                                      ],
                                    ),
                                  ],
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
                                  Text(
                                    'Delivery details',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    key: const ValueKey('receive-quantity'),
                                    controller: _quantityController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Quantity received',
                                      suffixText: 'units',
                                    ),
                                    validator: (value) {
                                      final quantity =
                                          int.tryParse(value?.trim() ?? '');
                                      return quantity == null || quantity <= 0
                                          ? 'Enter a positive whole number'
                                          : null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    key: const ValueKey('receive-note'),
                                    controller: _reasonController,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    decoration: const InputDecoration(
                                      labelText: 'Reference or note',
                                      hintText: 'e.g. Supplier delivery',
                                    ),
                                    validator: (value) =>
                                        (value?.trim().length ?? 0) < 3
                                            ? 'Enter a note of at least 3 characters'
                                            : null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            key: const ValueKey('receive-submit'),
                            onPressed: _saving ? null : _receive,
                            icon: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.move_to_inbox_outlined),
                            label: Text(
                              _saving ? 'Saving receipt...' : 'Confirm receipt',
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }

  Product? _productById(int? id) {
    for (final product in _products) {
      if (product.id == id) {
        return product;
      }
    }
    return null;
  }
}
