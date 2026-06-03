import '../../domain/entities/product.dart';

class ProductModel {
  final String id;
  final String name;
  final double price;
  final int stock;
  final String? sku;
  final String? barcode;
  final bool isArchived;
  final String? branchId;
  final String companyId;
  final String? categoryId;
  final String? categoryName;

  const ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.sku,
    this.barcode,
    required this.isArchived,
    this.branchId,
    required this.companyId,
    this.categoryId,
    this.categoryName,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    id: json['id'] as String,
    name: json['name'] as String,
    price: (json['price'] as num).toDouble(),
    stock: (json['stock'] as num?)?.toInt() ?? 0,
    sku: json['sku'] as String?,
    barcode: json['barcode'] as String?,
    isArchived: json['isArchived'] as bool? ?? false,
    branchId: json['branchId'] as String?,
    companyId: json['companyId'] as String,
    categoryId: json['categoryId'] as String?,
    categoryName: json['category'] != null && json['category'] is Map
        ? (json['category'] as Map<String, dynamic>)['name'] as String?
        : null,
  );

  Product toEntity() => Product(
    id: id,
    name: name,
    price: price,
    stock: stock,
    sku: sku,
    barcode: barcode,
    isArchived: isArchived,
    branchId: branchId,
    companyId: companyId,
    categoryId: categoryId,
    categoryName: categoryName,
  );
}

class TopProductModel {
  final String productId;
  final String name;
  final int totalSold;

  const TopProductModel({
    required this.productId,
    required this.name,
    required this.totalSold,
  });

  factory TopProductModel.fromJson(Map<String, dynamic> json) =>
      TopProductModel(
        productId: json['productId'] as String,
        name: json['name'] as String,
        totalSold: (json['totalSold'] as num).toInt(),
      );
}
