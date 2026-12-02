import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/data/repositories/category_repository.dart';
import 'package:smart_inventory/data/repositories/product_repository.dart';
import 'package:smart_inventory/services/product_service.dart';

void main() {
  late _FakeProductRepository productRepository;
  late ProductService service;

  setUp(() {
    productRepository = _FakeProductRepository();
    service = ProductService(
      repository: productRepository,
      categoryRepository: _FakeCategoryRepository(),
    );
  });

  test('trims product fields and rejects duplicate SKUs case-insensitively',
      () async {
    await service.create(_product(name: '  Keyboard ', sku: ' kb-01 '));

    expect(productRepository.products.single.name, 'Keyboard');
    expect(productRepository.products.single.sku, 'kb-01');
    await expectLater(
      service.create(_product(sku: 'KB-01')),
      throwsA(
        isA<ProductException>().having(
          (error) => error.message,
          'message',
          'A product with this SKU already exists',
        ),
      ),
    );
  });

  test('rejects negative quantities and non-positive prices', () async {
    await expectLater(
      service.create(_product(quantity: -1)),
      throwsA(isA<ProductException>()),
    );
    await expectLater(
      service.create(_product(price: 0)),
      throwsA(isA<ProductException>()),
    );
  });

  test('preserves quantity when product details are updated', () async {
    await service.create(_product(quantity: 8));
    final existing = productRepository.products.single;

    await service.update(
      _product(
        id: existing.id,
        name: 'Updated product',
        quantity: 0,
      ),
    );

    expect(productRepository.products.single.name, 'Updated product');
    expect(productRepository.products.single.quantity, 8);
  });

  test('soft deletion removes a product from active lookups', () async {
    await service.create(_product());
    final id = productRepository.products.single.id!;

    await service.delete(id);

    expect(await service.getById(id), isNull);
    expect(await service.getAll(), isEmpty);
    expect(productRepository.products.single.isDeleted, isTrue);
  });
}

Product _product({
  int? id,
  String name = 'Product',
  String sku = 'SKU-01',
  int quantity = 4,
  double price = 3.5,
}) {
  return Product(
    id: id,
    name: name,
    sku: sku,
    quantity: quantity,
    price: price,
    categoryId: 1,
    createdAt: '',
    updatedAt: '',
  );
}

class _FakeProductRepository extends ProductRepository {
  final List<Product> products = [];
  int _nextId = 1;

  @override
  Future<int> insert(Product product) async {
    final id = _nextId++;
    products.add(
      Product(
        id: id,
        name: product.name,
        sku: product.sku,
        quantity: product.quantity,
        price: product.price,
        categoryId: product.categoryId,
        createdAt: product.createdAt,
        updatedAt: product.updatedAt,
      ),
    );
    return id;
  }

  @override
  Future<int> update(Product product) async {
    final index = products.indexWhere((item) => item.id == product.id);
    if (index < 0) {
      return 0;
    }
    products[index] = product;
    return 1;
  }

  @override
  Future<int> softDelete(int id) async {
    final index = products.indexWhere((item) => item.id == id);
    if (index < 0) {
      return 0;
    }
    final product = products[index];
    products[index] = Product(
      id: product.id,
      name: product.name,
      sku: product.sku,
      quantity: product.quantity,
      price: product.price,
      categoryId: product.categoryId,
      isDeleted: true,
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
    );
    return 1;
  }

  @override
  Future<Product?> getById(int id) async {
    for (final product in products) {
      if (product.id == id && !product.isDeleted) {
        return product;
      }
    }
    return null;
  }

  @override
  Future<List<Product>> getAll() async =>
      products.where((product) => !product.isDeleted).toList();

  @override
  Future<Product?> getBySku(String sku, {int? excludingId}) async {
    for (final product in products) {
      if (!product.isDeleted &&
          product.id != excludingId &&
          product.sku.toLowerCase() == sku.toLowerCase()) {
        return product;
      }
    }
    return null;
  }
}

class _FakeCategoryRepository extends CategoryRepository {
  @override
  Future<Category?> getById(int id) async {
    if (id == 1) {
      return const Category(id: 1, name: 'Test category');
    }
    return null;
  }
}
