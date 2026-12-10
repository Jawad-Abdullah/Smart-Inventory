import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/widgets/loading_view.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({this.product, super.key});

  final Product? product;

  bool get isEditing => product != null;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  int? _categoryId;
  bool _saving = false;
  String? _skuError;
  String? _formError;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _skuController = TextEditingController(text: product?.sku ?? '');
    _quantityController = TextEditingController(
      text: product == null ? '' : '${product.quantity}',
    );
    _priceController = TextEditingController(
      text: product == null ? '' : product.price.toString(),
    );
    _categoryId = product?.categoryId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CategoryProvider>().loadCategories();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }
    final categoryId = _categoryId;
    if (categoryId == null) {
      return;
    }
    final currentProduct = widget.product;
    final quantity = currentProduct == null
        ? int.tryParse(_quantityController.text.trim())
        : currentProduct.quantity;
    final price = double.tryParse(_priceController.text.trim());
    if (quantity == null || price == null) {
      return;
    }

    setState(() {
      _saving = true;
      _skuError = null;
      _formError = null;
    });
    final provider = context.read<ProductProvider>();
    provider.clearError();
    final product = Product(
      id: currentProduct?.id,
      name: _nameController.text,
      sku: _skuController.text,
      quantity: quantity,
      price: price,
      categoryId: categoryId,
      createdAt: currentProduct?.createdAt ?? '',
      updatedAt: currentProduct?.updatedAt ?? '',
    );
    final saved = currentProduct == null
        ? await provider.create(product)
        : await provider.update(product);
    if (!mounted) {
      return;
    }
    if (saved) {
      Navigator.of(context).pop(true);
      return;
    }

    final error = provider.error ?? 'Unable to save product';
    setState(() {
      _saving = false;
      if (error == 'A product with this SKU already exists') {
        _skuError = error;
      } else {
        _formError = error;
      }
    });
    _formKey.currentState?.validate();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Product name is required';
    }
    return null;
  }

  String? _validateSku(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'SKU is required';
    }
    return _skuError;
  }

  String? _validateQuantity(String? value) {
    final quantity = int.tryParse(value?.trim() ?? '');
    if (quantity == null) {
      return 'Enter a whole number';
    }
    if (quantity < 0) {
      return 'Quantity cannot be negative';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final price = double.tryParse(value?.trim() ?? '');
    if (price == null || !price.isFinite) {
      return 'Enter a valid price';
    }
    if (price <= 0) {
      return 'Price must be greater than 0';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit product' : 'Add product'),
      ),
      body: categories.loading && categories.list.isEmpty
          ? const LoadingView(message: 'Loading categories...')
          : _buildForm(categories.list, categories.error),
    );
  }

  Widget _buildForm(List<Category> categories, String? categoryError) {
    final selectedCategoryId = categories.any(
      (category) => category.id == _categoryId,
    )
        ? _categoryId
        : null;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Product name',
              border: OutlineInputBorder(),
            ),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: _validateName,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _skuController,
            decoration: const InputDecoration(
              labelText: 'SKU',
              border: OutlineInputBorder(),
            ),
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            validator: _validateSku,
            onChanged: (_) {
              if (_skuError != null) {
                setState(() => _skuError = null);
              }
            },
          ),
          const SizedBox(height: 16),
          if (widget.isEditing)
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Quantity',
                border: OutlineInputBorder(),
              ),
              child: Text('${widget.product!.quantity}'),
            )
          else
            TextFormField(
              controller: _quantityController,
              decoration: const InputDecoration(
                labelText: 'Starting quantity',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
              ],
              validator: _validateQuantity,
            ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _priceController,
            decoration: const InputDecoration(
              labelText: 'Price',
              prefixText: '$currencyCode ',
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _save(),
            validator: _validatePrice,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            value: selectedCategoryId,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
            items: categories
                .where((category) => category.id != null)
                .map(
                  (category) => DropdownMenuItem<int>(
                    value: category.id,
                    child: Text(category.name),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) => setState(() => _categoryId = value),
            validator: (value) => value == null ? 'Select a category' : null,
          ),
          if (categoryError != null && categories.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              categoryError,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(
              onPressed: context.read<CategoryProvider>().loadCategories,
              child: const Text('Retry loading categories'),
            ),
          ],
          if (_formError != null) ...[
            const SizedBox(height: 16),
            Text(
              _formError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.isEditing ? 'Save changes' : 'Add product'),
          ),
        ],
      ),
    );
  }
}
