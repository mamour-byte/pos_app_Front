import '../../domain/entities/product_category.dart';

class ProductCategoryModel {
  final String id;
  final String name;
  final String companyId;
  final int? productCount;
  final DateTime? createdAt;

  const ProductCategoryModel({
    required this.id,
    required this.name,
    required this.companyId,
    this.productCount,
    this.createdAt,
  });

  factory ProductCategoryModel.fromJson(Map<String, dynamic> json) => ProductCategoryModel(
        id: json['id'] as String,
        name: json['name'] as String,
        companyId: json['companyId'] as String,
        productCount: json['productCount'] as int?,
        createdAt: json['createdAt'] != null 
            ? DateTime.parse(json['createdAt'] as String) 
            : null,
      );

  ProductCategory toEntity() => ProductCategory(
        id: id,
        name: name,
        companyId: companyId,
        productCount: productCount,
        createdAt: createdAt,
      );
}
