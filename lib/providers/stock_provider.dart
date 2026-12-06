import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:smart_inventory/services/stock_service.dart';

class StockProvider extends ChangeNotifier {
  StockProvider({StockService? service}) : _service = service ?? StockService();

  final StockService _service;
  bool _loading = false;
  String? _error;

  bool get loading => _loading;
  String? get error => _error;

  Future<bool> changeStock({
    required int productId,
    required StockChangeType type,
    required num amount,
    required String reason,
    required int userId,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.changeStock(
        productId: productId,
        type: type,
        amount: amount,
        reason: reason,
        userId: userId,
      );
      return true;
    } on StockException catch (error) {
      _error = error.message;
      return false;
    } catch (error) {
      _error = 'Unable to update stock: $error';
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
