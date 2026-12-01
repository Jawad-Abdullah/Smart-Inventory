import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/services/category_service.dart';

class CategoryProvider extends ChangeNotifier {
  CategoryProvider({CategoryService? service})
      : _service = service ?? CategoryService();

  final CategoryService _service;
  List<Category> _list = const [];
  bool _loading = false;
  String? _error;

  List<Category> get list => _list;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadCategories() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _list = await _service.getAll();
    } catch (error) {
      _error = 'Unable to load categories: $error';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> add(String name) async {
    return _runMutation(() async {
      await _service.add(name);
    });
  }

  Future<bool> update(int id, String name) async {
    return _runMutation(() async {
      await _service.update(id, name);
    });
  }

  Future<bool> delete(int id) async {
    return _runMutation(() async {
      await _service.delete(id);
    });
  }

  Future<bool> _runMutation(Future<void> Function() mutation) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await mutation();
      _list = await _service.getAll();
      return true;
    } on CategoryException catch (error) {
      _error = error.message;
      return false;
    } catch (error) {
      _error = 'Unable to update categories: $error';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_error == null) {
      return;
    }
    _error = null;
    notifyListeners();
  }
}
