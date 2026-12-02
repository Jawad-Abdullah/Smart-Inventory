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

  Future<List<Product>> getAll() => _repository.getAll();

  Future<Product?> getById(int id) => _repository.getById(id);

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
