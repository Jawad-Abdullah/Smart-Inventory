import 'package:sqflite/sqflite.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/repositories/category_repository.dart';

class CategoryService {
  CategoryService({CategoryRepository? repository})
      : _repository = repository ?? CategoryRepository();

  final CategoryRepository _repository;

  Future<List<Category>> getAll() => _repository.getAll();

  Future<int> add(String name) async {
    final normalizedName = _validateName(name);
    if (await _repository.getByName(normalizedName) != null) {
      throw const CategoryException('A category with this name already exists');
    }
    try {
      return await _repository.insert(Category(name: normalizedName));
    } on DatabaseException catch (error) {
      if (_isDuplicateName(error)) {
        throw const CategoryException(
          'A category with this name already exists',
        );
      }
      rethrow;
    }
  }

  Future<void> update(int id, String name) async {
    final normalizedName = _validateName(name);
    if (await _repository.getById(id) == null) {
      throw const CategoryException('Category not found');
    }
    if (await _repository.getByName(normalizedName, excludingId: id) != null) {
      throw const CategoryException('A category with this name already exists');
    }
    try {
      final updatedCount = await _repository.update(
        Category(id: id, name: normalizedName),
      );
      if (updatedCount == 0) {
        throw const CategoryException('Category not found');
      }
    } on DatabaseException catch (error) {
      if (_isDuplicateName(error)) {
        throw const CategoryException(
          'A category with this name already exists',
        );
      }
      rethrow;
    }
  }

  Future<void> delete(int id) async {
    if (await _repository.getById(id) == null) {
      throw const CategoryException('Category not found');
    }
    final productCount = await _repository.countProductsInCategory(id);
    if (productCount > 0) {
      throw CategoryException(
        'Cannot delete: $productCount '
        '${productCount == 1 ? 'product uses' : 'products use'} this category',
      );
    }
    final deletedCount = await _repository.delete(id);
    if (deletedCount == 0) {
      throw const CategoryException('Category not found');
    }
  }

  String _validateName(String name) {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw const CategoryException('Category name is required');
    }
    if (normalizedName.length < 2 || normalizedName.length > 30) {
      throw const CategoryException(
        'Category name must be between 2 and 30 characters',
      );
    }
    return normalizedName;
  }

  bool _isDuplicateName(DatabaseException error) {
    return error
        .toString()
        .contains('UNIQUE constraint failed: categories.name');
  }
}

class CategoryException implements Exception {
  const CategoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
