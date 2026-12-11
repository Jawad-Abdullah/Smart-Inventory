import 'dart:async';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, debugPrint, kDebugMode;
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  ProductProvider({ProductService? service})
      : _service = service ?? ProductService();

  final ProductService _service;
  List<Product> _list = const [];
  Product? _selectedProduct;
  bool _loading = false;
  bool _isLoadingMore = false;
  String? _error;
  String _searchText = '';
  int? _selectedCategoryId;
  String _sortBy = 'created_at';
  String _order = 'DESC';
  bool _lowStockOnly = false;
  int _page = 1;
  final int _pageSize = 10;
  int _total = 0;
  bool _hasMore = false;
  int _requestId = 0;
  Timer? _searchDebounce;

  List<Product> get list => _list;
  Product? get selectedProduct => _selectedProduct;
  bool get loading => _loading;
  String? get error => _error;
  String get searchText => _searchText;
  int? get selectedCategoryId => _selectedCategoryId;
  String get sortBy => _sortBy;
  String get order => _order;
  bool get lowStockOnly => _lowStockOnly;
  int get page => _page;
  int get pageSize => _pageSize;
  int get total => _total;
  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  Future<void> loadProducts() async {
    await _loadFirstPage();
  }

  Future<List<Product>> getAllProducts() => _service.getAll();

  void setSearch(String value) {
    _searchText = value;
    _requestId++;
    _page = 1;
    _hasMore = false;
    _isLoadingMore = false;
    _searchDebounce?.cancel();
    notifyListeners();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      _loadFirstPage();
    });
  }

  Future<void> setCategory(int? categoryId) async {
    if (_selectedCategoryId == categoryId) {
      return;
    }
    _searchDebounce?.cancel();
    _selectedCategoryId = categoryId;
    await _loadFirstPage();
  }

  Future<void> setSort(String sortBy, String order) async {
    if (_sortBy == sortBy && _order == order) {
      return;
    }
    _searchDebounce?.cancel();
    _sortBy = sortBy;
    _order = order;
    await _loadFirstPage();
  }

  Future<void> toggleLowStock() async {
    _lowStockOnly = !_lowStockOnly;
    await _loadFirstPage();
  }

  Future<void> showLowStockOnly() async {
    _searchDebounce?.cancel();
    _searchText = '';
    _selectedCategoryId = null;
    _sortBy = 'created_at';
    _order = 'DESC';
    _lowStockOnly = true;
    await _loadFirstPage();
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchText = '';
    _selectedCategoryId = null;
    _sortBy = 'created_at';
    _order = 'DESC';
    _lowStockOnly = false;
    await _loadFirstPage();
  }

  Future<int?> generateSampleProducts() {
    return _runCountMutation(_service.generateSampleProducts);
  }

  Future<int?> deleteSampleProducts() {
    return _runCountMutation(_service.deleteSampleProducts);
  }

  Future<void> loadMore() async {
    if (!_hasMore || _isLoadingMore || _loading) {
      return;
    }
    final requestId = _requestId;
    final nextPage = _page + 1;
    _isLoadingMore = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _fetchPage(offset: _page * _pageSize);
      if (requestId != _requestId) {
        return;
      }
      _list = [..._list, ...result.products];
      _page = nextPage;
      _total = result.total;
      _hasMore = _list.length < _total;
    } catch (error) {
      if (requestId == _requestId) {
        _error = 'Unable to load more products: $error';
      }
    } finally {
      if (requestId == _requestId) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadFirstPage() async {
    final requestId = ++_requestId;
    _loading = true;
    _isLoadingMore = false;
    _error = null;
    _page = 1;
    _hasMore = false;
    notifyListeners();
    try {
      final result = await _fetchPage(offset: 0);
      if (requestId != _requestId) {
        return;
      }
      _list = result.products;
      _total = result.total;
      _hasMore = _list.length < _total;
    } catch (error) {
      if (requestId == _requestId) {
        _error = 'Unable to load products: $error';
      }
    } finally {
      if (requestId == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<_ProductPageData> _fetchPage({required int offset}) async {
    final products = await _service.getProducts(
      search: _searchText,
      categoryId: _selectedCategoryId,
      sortBy: _sortBy,
      order: _order,
      lowStockOnly: _lowStockOnly,
      limit: _pageSize,
      offset: offset,
    );
    final total = await _service.getProductsCount(
      search: _searchText,
      categoryId: _selectedCategoryId,
      lowStockOnly: _lowStockOnly,
    );
    if (kDebugMode) {
      debugPrint(
        'Products query: ${products.length} returned, $total matching '
        '(offset $offset, limit $_pageSize)',
      );
    }
    return _ProductPageData(products: products, total: total);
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
    _searchDebounce?.cancel();
    final requestId = ++_requestId;
    _loading = true;
    _isLoadingMore = false;
    _error = null;
    notifyListeners();
    try {
      await mutation();
      final result = await _fetchPage(offset: 0);
      if (requestId == _requestId) {
        _list = result.products;
        _total = result.total;
        _page = 1;
        _hasMore = _list.length < _total;
      }
      return true;
    } on ProductException catch (error) {
      _error = error.message;
      return false;
    } catch (error) {
      _error = 'Unable to save product: $error';
      return false;
    } finally {
      if (requestId == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<int?> _runCountMutation(Future<int> Function() mutation) async {
    _searchDebounce?.cancel();
    final requestId = ++_requestId;
    _loading = true;
    _isLoadingMore = false;
    _error = null;
    notifyListeners();
    try {
      final count = await mutation();
      final result = await _fetchPage(offset: 0);
      if (requestId == _requestId) {
        _list = result.products;
        _total = result.total;
        _page = 1;
        _hasMore = _list.length < _total;
      }
      return count;
    } on ProductException catch (error) {
      _error = error.message;
      return null;
    } catch (error) {
      _error = 'Unable to update sample products: $error';
      return null;
    } finally {
      if (requestId == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void clearError() {
    if (_error == null) {
      return;
    }
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}

class _ProductPageData {
  const _ProductPageData({required this.products, required this.total});

  final List<Product> products;
  final int total;
}
