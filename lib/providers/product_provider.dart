import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  ProductProvider({ProductService? service})
      : _service = service ?? ProductService();

  final ProductService _service;
  List<Product> _list = const [];
  Product? _selectedProduct;
  bool _loading = false;
  String? _error;

  List<Product> get list => _list;
  Product? get selectedProduct => _selectedProduct;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadProducts() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _list = await _service.getAll();
    } catch (error) {
      _error = 'Unable to load products: $error';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Product?> getById(int id) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _selectedProduct = await _service.getById(id);
      if (_selectedProduct == null) {
        _error = 'Product not found';
      }
      return _selectedProduct;
    } catch (error) {
      _error = 'Unable to load product: $error';
      return null;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> create(Product product) async {
    return _runMutation(() async {
      await _service.create(product);
    });
  }

  Future<bool> update(Product product) async {
    return _runMutation(() async {
      await _service.update(product);
    });
  }

  Future<bool> delete(int id) async {
    return _runMutation(() async {
      await _service.delete(id);
      if (_selectedProduct?.id == id) {
        _selectedProduct = null;
      }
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
    } on ProductException catch (error) {
      _error = error.message;
      return false;
    } catch (error) {
      _error = 'Unable to save product: $error';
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
