class ProductCategory {
  final String id;
  final String name;
  final String companyId;
  final int? productCount;
  final DateTime? createdAt;

  const ProductCategory({
    required this.id,
    required this.name,
    required this.companyId,
    this.productCount,
    this.createdAt,
  });

  ProductCategory copyWith({
    String? id,
    String? name,
    String? companyId,
    int? productCount,
    DateTime? createdAt,
  }) {
    return ProductCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      companyId: companyId ?? this.companyId,
      productCount: productCount ?? this.productCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ProductCategory && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ProductCategory(id: $id, name: $name, companyId: $companyId)';
}
