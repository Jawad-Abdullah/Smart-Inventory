import 'dart:async';

import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/data/repositories/stock_history_repository.dart';

class HistoryProvider extends ChangeNotifier {
  HistoryProvider({StockHistoryRepository? repository})
      : _repository = repository ?? StockHistoryRepository();

  final StockHistoryRepository _repository;
  List<StockHistory> _list = const [];
  bool _loading = false;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  final int _pageSize = 10;
  int _total = 0;
  bool _hasMore = false;
  int? _productId;
  int? _userId;
  String _search = '';
  DateTime? _fromDate;
  DateTime? _toDate;
  int _requestId = 0;
  int _historyNavigationRequest = 0;
  Timer? _searchDebounce;

  List<StockHistory> get list => _list;
  bool get loading => _loading;
  bool get isLoadingMore => _isLoadingMore;
  String? get error => _error;
  int get page => _page;
  int get pageSize => _pageSize;
  int get total => _total;
  bool get hasMore => _hasMore;
  bool get isEmpty => !_loading && _list.isEmpty && _error == null;
  int? get productId => _productId;
  int? get userId => _userId;
  String get search => _search;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;
  int get historyNavigationRequest => _historyNavigationRequest;

  Future<void> loadHistory({
    int? productId,
    int? userId,
    String? search,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    _productId = productId;
    _userId = userId;
    _search = search?.trim() ?? '';
    _fromDate = fromDate;
    _toDate = toDate;
    _searchDebounce?.cancel();
    await _loadFirstPage();
  }

  void setSearch(String value) {
    _search = value;
    _searchDebounce?.cancel();
    notifyListeners();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      _loadFirstPage();
    });
  }

  Future<void> setDateRange(DateTimeRange? range) async {
    _searchDebounce?.cancel();
    _fromDate = range == null
        ? null
        : DateTime(range.start.year, range.start.month, range.start.day);
    _toDate = range == null
        ? null
        : DateTime(
            range.end.year,
            range.end.month,
            range.end.day,
            23,
            59,
            59,
            999,
          );
    await _loadFirstPage();
  }

  Future<void> setMineOnly(bool value, int? currentUserId) async {
    _searchDebounce?.cancel();
    _userId = value ? currentUserId : null;
    await _loadFirstPage();
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _productId = null;
    _userId = null;
    _search = '';
    _fromDate = null;
    _toDate = null;
    await _loadFirstPage();
  }

  Future<void> openProductHistory(int productId) async {
    _productId = productId;
    _userId = null;
    _search = '';
    _fromDate = null;
    _toDate = null;
    _searchDebounce?.cancel();
    _historyNavigationRequest++;
    notifyListeners();
    await _loadFirstPage();
  }

  Future<void> refresh() async {
    await _loadFirstPage();
  }

  Future<List<StockHistory>> getHistoryForReport({
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final count = await _repository.getHistoryCount(
      fromDate: fromDate,
      toDate: toDate,
    );
    if (count == 0) {
      return const [];
    }
    return _repository.getHistory(
      fromDate: fromDate,
      toDate: toDate,
      limit: count,
    );
  }

  Future<void> loadMore() async {
    if (!_hasMore || _isLoadingMore || _loading) {
      return;
    }
    final requestId = _requestId;
    _isLoadingMore = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _fetchPage(offset: _page * _pageSize);
      if (requestId != _requestId) {
        return;
      }
      _list = [..._list, ...result.records];
      _page++;
      _total = result.total;
      _hasMore = _list.length < _total;
    } catch (error) {
      if (requestId == _requestId) {
        _error = 'Unable to load more history: $error';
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
      _list = result.records;
      _total = result.total;
      _hasMore = _list.length < _total;
    } catch (error) {
      if (requestId == _requestId) {
        _error = 'Unable to load history: $error';
      }
    } finally {
      if (requestId == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<_HistoryPage> _fetchPage({required int offset}) async {
    final records = await _repository.getHistory(
      productId: _productId,
      userId: _userId,
      search: _search,
      fromDate: _fromDate,
      toDate: _toDate,
      limit: _pageSize,
      offset: offset,
    );
    final total = await _repository.getHistoryCount(
      productId: _productId,
      userId: _userId,
      search: _search,
      fromDate: _fromDate,
      toDate: _toDate,
    );
    return _HistoryPage(records: records, total: total);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}

class _HistoryPage {
  const _HistoryPage({required this.records, required this.total});

  final List<StockHistory> records;
  final int total;
}
