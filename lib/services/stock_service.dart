import 'package:smart_inventory/data/repositories/stock_repository.dart';

enum StockChangeType { inStock, outStock }

class StockService {
  StockService({StockRepository? repository})
      : _repository = repository ?? StockRepository();

  final StockRepository _repository;

  Future<StockChangeResult> changeStock({
    required int productId,
    required StockChangeType type,
    required num amount,
    required String reason,
    required int userId,
  }) async {
    if (productId <= 0) {
      throw const StockException('Product not found');
    }
    if (!amount.isFinite ||
        amount <= 0 ||
        amount != amount.truncateToDouble()) {
      throw const StockException('Amount must be a positive whole number');
    }
    if (userId <= 0) {
      throw const StockException('User not found');
    }
    final normalizedReason = reason.trim();
    if (normalizedReason.length < 3) {
      throw const StockException(
        'Reason must be at least 3 characters',
      );
    }
    final integerAmount = amount.toInt();
    final changeAmount =
        type == StockChangeType.inStock ? integerAmount : -integerAmount;
    try {
      return await _repository.changeStock(
        productId: productId,
        userId: userId,
        changeAmount: changeAmount,
        reason: normalizedReason,
      );
    } on StockRepositoryException catch (error) {
      throw StockException(error.message);
    }
  }
}

class StockException implements Exception {
  const StockException(this.message);

  final String message;

  @override
  String toString() => message;
}
