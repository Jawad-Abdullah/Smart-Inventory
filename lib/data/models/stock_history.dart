class StockHistory {
  const StockHistory({
    this.id,
    required this.productId,
    required this.userId,
    required this.changeAmount,
    required this.quantityAfter,
    required this.reason,
    required this.createdAt,
  });

  final int? id;
  final int productId;
  final int userId;
  final int changeAmount;
  final int quantityAfter;
  final String reason;
  final String createdAt;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'product_id': productId,
      'user_id': userId,
      'change_amount': changeAmount,
      'quantity_after': quantityAfter,
      'reason': reason,
      'created_at': createdAt,
    };
  }

  factory StockHistory.fromMap(Map<String, Object?> map) {
    return StockHistory(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      userId: map['user_id'] as int,
      changeAmount: map['change_amount'] as int,
      quantityAfter: map['quantity_after'] as int,
      reason: map['reason'] as String,
      createdAt: map['created_at'] as String,
    );
  }
}
