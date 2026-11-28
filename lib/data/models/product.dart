class Product {
  const Product({
    this.id,
    required this.name,
    required this.sku,
    required this.quantity,
    required this.price,
    required this.categoryId,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String sku;
  final int quantity;
  final double price;
  final int categoryId;
  final bool isDeleted;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'sku': sku,
      'quantity': quantity,
      'price': price,
      'category_id': categoryId,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory Product.fromMap(Map<String, Object?> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      sku: map['sku'] as String,
      quantity: map['quantity'] as int,
      price: (map['price'] as num).toDouble(),
      categoryId: map['category_id'] as int,
      isDeleted: (map['is_deleted'] as int) == 1,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }
}
