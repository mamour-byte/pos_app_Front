class Product {
  final String id;
  final String name;
  final double price;
  final double? costPrice;
  final int stock;
  final bool isArchived;
  final String companyId;
  final String? branchId;
  final String? sku;
  final String? barcode;
  final DateTime? createdAt;
  final String? categoryId;
  final String? categoryName;
  final bool trackStock;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    this.costPrice,
    required this.stock,
    this.isArchived = false,
    required this.companyId,
    this.branchId,
    this.sku,
    this.barcode,
    this.createdAt,
    this.categoryId,
    this.categoryName,
    this.trackStock = false,
  });

  bool get isInStock => stock > 0 && !isArchived;
  bool get isLowStock => stock > 0 && stock < 5;
  bool get isOutOfStock => stock <= 0;
  String get formattedPrice => '${price.toStringAsFixed(0)} FCFA';

  Product copyWith({
    String? id,
    String? name,
    double? price,
    double? costPrice,
    int? stock,
    bool? isArchived,
    String? companyId,
    String? branchId,
    String? sku,
    String? barcode,
    String? categoryId,
    String? categoryName,
    bool? trackStock,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      costPrice: costPrice ?? this.costPrice,
      stock: stock ?? this.stock,
      isArchived: isArchived ?? this.isArchived,
      companyId: companyId ?? this.companyId,
      branchId: branchId ?? this.branchId,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      createdAt: createdAt,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      trackStock: trackStock ?? this.trackStock,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Product && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Product(id: $id, name: $name, price: $price, costPrice: $costPrice, stock: $stock)';
}
