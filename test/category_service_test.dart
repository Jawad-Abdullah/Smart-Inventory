import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/repositories/category_repository.dart';
import 'package:smart_inventory/services/category_service.dart';

void main() {
  late _FakeCategoryRepository repository;
  late CategoryService service;

  setUp(() {
    repository = _FakeCategoryRepository();
    service = CategoryService(repository: repository);
  });

  test('trims and inserts a valid category name', () async {
    await service.add('  Bakery  ');

    expect(repository.categories.single.name, 'Bakery');
  });

  test('rejects duplicate category names case-insensitively', () async {
    await service.add('Bakery');

    await expectLater(
      service.add('bakery'),
      throwsA(
        isA<CategoryException>().having(
          (error) => error.message,
          'message',
          'A category with this name already exists',
        ),
      ),
    );
  });

  test('blocks deletion while products use the category', () async {
    await service.add('Bakery');
    repository.productCounts[1] = 2;

    await expectLater(
      service.delete(1),
      throwsA(
        isA<CategoryException>().having(
          (error) => error.message,
          'message',
          'Cannot delete: 2 products use this category',
        ),
      ),
    );
    expect(repository.categories, hasLength(1));
  });

  test('rejects names outside the supported length', () async {
    await expectLater(
      service.add('A'),
      throwsA(isA<CategoryException>()),
    );
  });
}

class _FakeCategoryRepository extends CategoryRepository {
  final List<Category> categories = [];
  final Map<int, int> productCounts = {};
  int _nextId = 1;

  @override
  Future<Category?> getByName(String name, {int? excludingId}) async {
    for (final category in categories) {
      if (category.id != excludingId &&
          category.name.toLowerCase() == name.toLowerCase()) {
        return category;
      }
    }
    return null;
  }

  @override
  Future<Category?> getById(int id) async {
    for (final category in categories) {
      if (category.id == id) {
        return category;
      }
    }
    return null;
  }

  @override
  Future<int> insert(Category category) async {
    final id = _nextId++;
    categories.add(Category(id: id, name: category.name));
    return id;
  }

  @override
  Future<int> update(Category category) async {
    final index = categories.indexWhere((item) => item.id == category.id);
    if (index < 0) {
      return 0;
    }
    categories[index] = category;
    return 1;
  }

  @override
  Future<int> delete(int id) async {
    final count = categories.length;
    categories.removeWhere((category) => category.id == id);
    return categories.length == count ? 0 : 1;
  }

  @override
  Future<int> countProductsInCategory(int categoryId) async {
    return productCounts[categoryId] ?? 0;
  }

  @override
  Future<List<Category>> getAll() async => categories;
}
