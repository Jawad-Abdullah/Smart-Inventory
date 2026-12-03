import 'dart:math';

import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/repositories/category_repository.dart';
import 'package:smart_inventory/data/repositories/product_repository.dart';

class ProductService {
  ProductService({
    ProductRepository? repository,
    CategoryRepository? categoryRepository,
  })  : _repository = repository ?? ProductRepository(),
        _categoryRepository = categoryRepository ?? CategoryRepository();

  final ProductRepository _repository;
  final CategoryRepository _categoryRepository;
  final Random _random = Random.secure();

  Future<List<Product>> getAll() => _repository.getAll();

  Future<List<Product>> getProducts({
    String? search,
    int? categoryId,
    String sortBy = 'created_at',
    String order = 'DESC',
    bool lowStockOnly = false,
    int limit = 10,
    int offset = 0,
  }) {
    return _repository.getProducts(
      search: search,
      categoryId: categoryId,
      sortBy: sortBy,
      order: order,
      lowStockOnly: lowStockOnly,
      limit: limit,
      offset: offset,
    );
  }

  Future<int> getProductsCount({
    String? search,
    int? categoryId,
    bool lowStockOnly = false,
  }) {
    return _repository.getProductsCount(
      search: search,
      categoryId: categoryId,
      lowStockOnly: lowStockOnly,
    );
  }

  Future<Product?> getById(int id) => _repository.getById(id);

  Future<int> generateSampleProducts({int count = 200}) async {
    if (count <= 0) {
      throw const ProductException('Sample product count must be positive');
    }
    final categories = await _categoryRepository.getAll();
    final categoryIds = categories
        .map((category) => category.id)
        .whereType<int>()
        .toList(growable: false);
    if (categoryIds.isEmpty) {
      throw const ProductException(
        'Create at least one category before generating sample products',
      );
    }

    const sampleNames = [
      'Notebook',
      'Water Bottle',
      'Desk Lamp',
      'Wireless Mouse',
      'Travel Mug',
      'Phone Charger',
      'Storage Box',
      'Headphones',
      'Ballpoint Pen',
      'USB Drive',
    ];
    final now = DateTime.now();
    final skuSeed = '${now.microsecondsSinceEpoch}-${_random.nextInt(1000000)}';
    final products = List<Product>.generate(count, (index) {
      final timestamp =
          now.add(Duration(microseconds: index)).toIso8601String();
      return Product(
        name: 'Sample ${sampleNames[index % sampleNames.length]} ${index + 1}',
        sku: 'SAMPLE-$skuSeed-${index + 1}',
        quantity: _random.nextInt(51),
        price: (_random.nextInt(499001) + 999) / 100,
        categoryId: categoryIds[_random.nextInt(categoryIds.length)],
        createdAt: timestamp,
        updatedAt: timestamp,
      );
    }, growable: false);
    return _repository.insertMany(products);
  }

  Future<int> deleteSampleProducts() => _repository.softDeleteSamples();

  Future<int> create(Product product) async {
    final validated = await _validate(product);
    final timestamp = DateTime.now().toIso8601String();
    try {
      return await _repository.insert(
        Product(
          name: validated.name,
          sku: validated.sku,
          quantity: validated.quantity,
          price: validated.price,
          categoryId: validated.categoryId,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
    } on DatabaseException catch (error) {
      if (_isDuplicateSku(error)) {
        throw const ProductException('A product with this SKU already exists');
      }
      rethrow;
    }
  }

  Future<void> update(Product product) async {
    final id = product.id;
    if (id == null) {
      throw const ProductException('Product ID is required');
    }
    final existing = await _repository.getById(id);
    if (existing == null) {
      throw const ProductException('Product not found');
    }
    final validated = await _validate(product, excludingId: id);
    try {
      final updatedCount = await _repository.update(
        Product(
          id: id,
          name: validated.name,
          sku: validated.sku,
          quantity: existing.quantity,
          price: validated.price,
          categoryId: validated.categoryId,
          createdAt: existing.createdAt,
          updatedAt: DateTime.now().toIso8601String(),
        ),
      );
      if (updatedCount == 0) {
        throw const ProductException('Product not found');
      }
    } on DatabaseException catch (error) {
      if (_isDuplicateSku(error)) {
        throw const ProductException('A product with this SKU already exists');
      }
      rethrow;
    }
  }

  Future<void> delete(int id) async {
    if (await _repository.getById(id) == null) {
      throw const ProductException('Product not found');
    }
    final deletedCount = await _repository.softDelete(id);
    if (deletedCount == 0) {
      throw const ProductException('Product not found');
    }
  }

  Future<Product> _validate(
    Product product, {
    int? excludingId,
  }) async {
    final name = product.name.trim();
    final sku = product.sku.trim();
    if (name.isEmpty) {
      throw const ProductException('Product name is required');
    }
    if (sku.isEmpty) {
      throw const ProductException('SKU is required');
    }
    if (product.quantity < 0) {
      throw const ProductException('Quantity cannot be negative');
    }
    if (!product.price.isFinite || product.price <= 0) {
      throw const ProductException('Price must be greater than 0');
    }
    if (await _categoryRepository.getById(product.categoryId) == null) {
      throw const ProductException('Select a valid category');
    }
    if (await _repository.getBySku(sku, excludingId: excludingId) != null) {
      throw const ProductException('A product with this SKU already exists');
    }
    return Product(
      id: product.id,
      name: name,
      sku: sku,
      quantity: product.quantity,
      price: product.price,
      categoryId: product.categoryId,
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
    );
  }

  bool _isDuplicateSku(DatabaseException error) {
    return error.toString().contains('UNIQUE constraint failed: products.sku');
  }
}

class ProductException implements Exception {
  const ProductException(this.message);

  final String message;

  @override
  String toString() => message;
}
