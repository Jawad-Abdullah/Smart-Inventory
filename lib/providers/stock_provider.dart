import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:smart_inventory/data/repositories/stock_repository.dart';
import 'package:smart_inventory/services/stock_service.dart';

class StockProvider extends ChangeNotifier {
  StockProvider({StockService? service}) : _service = service ?? StockService();

  final StockService _service;
  bool _loading = false;
  String? _error;
  StockChangeResult? _lastResult;

  bool get loading => _loading;
  String? get error => _error;
  StockChangeResult? get lastResult => _lastResult;

  Future<StockChangeResult?> changeStock({
    required int productId,
    required StockChangeType type,
    required num amount,
    required String reason,
    required int userId,
  }) async {
    _loading = true;
    _error = null;
    _lastResult = null;
    notifyListeners();
    try {
      _lastResult = await _service.changeStock(
        productId: productId,
        type: type,
        amount: amount,
        reason: reason,
        userId: userId,
      );
      return _lastResult;
    } on StockException catch (error) {
      _error = error.message;
      return null;
    } catch (error) {
      _error = 'Unable to update stock: $error';
      return null;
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
