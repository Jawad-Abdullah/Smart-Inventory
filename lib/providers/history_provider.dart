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
  DateTime? _fromDate;
  DateTime? _toDate;
  int _requestId = 0;

  List<StockHistory> get list => _list;
  bool get loading => _loading;
  bool get isLoadingMore => _isLoadingMore;
  String? get error => _error;
  int get page => _page;
  int get pageSize => _pageSize;
  int get total => _total;
  bool get hasMore => _hasMore;
  bool get isEmpty => !_loading && _list.isEmpty && _error == null;

  Future<void> loadHistory({
    int? productId,
    int? userId,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    _productId = productId;
    _userId = userId;
    _fromDate = fromDate;
    _toDate = toDate;
    await _loadFirstPage();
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
      fromDate: _fromDate,
      toDate: _toDate,
      limit: _pageSize,
      offset: offset,
    );
    final total = await _repository.getHistoryCount(
      productId: _productId,
      userId: _userId,
      fromDate: _fromDate,
      toDate: _toDate,
    );
    return _HistoryPage(records: records, total: total);
  }
}

class _HistoryPage {
  const _HistoryPage({required this.records, required this.total});

  final List<StockHistory> records;
  final int total;
}
