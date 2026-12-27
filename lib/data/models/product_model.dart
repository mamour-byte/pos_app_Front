import '../../domain/entities/product.dart';

class ProductModel {
  final String id;
  final String name;
  final double price;
  final double? costPrice;
  final int stock;
  final String? sku;
  final String? barcode;
  final bool isArchived;
  final String? branchId;
  final String companyId;
  final String? categoryId;
  final String? categoryName;
  final bool trackStock;

  const ProductModel({
    required this.id,
    required this.name,
    required this.price,
    this.costPrice,
    required this.stock,
    this.sku,
    this.barcode,
    required this.isArchived,
    this.branchId,
    required this.companyId,
    this.categoryId,
    this.categoryName,
    this.trackStock = false,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    id: json['id'] as String,
    name: json['name'] as String,
    price: (json['price'] as num).toDouble(),
    costPrice: json['costPrice'] != null
        ? (json['costPrice'] as num).toDouble()
        : null,
    stock: _parseStock(json),
    sku: json['sku'] as String?,
    barcode: json['barcode'] as String?,
    isArchived: json['isArchived'] as bool? ?? false,
    branchId: json['branchId'] as String?,
    companyId: json['companyId'] as String,
    categoryId: json['categoryId'] as String?,
    categoryName: json['category'] != null && json['category'] is Map
        ? (json['category'] as Map<String, dynamic>)['name'] as String?
        : null,
    trackStock: json['trackStock'] as bool? ?? false,
  );

  static int _parseStock(Map<String, dynamic> json) {
    // Si trackStock est false, le stock n'est pas suivi
    final trackStock = json['trackStock'] as bool? ?? false;
    if (!trackStock) return 0;

    // Essayer de lire depuis le tableau stocks (par branche)
    if (json['stocks'] is List && json['stocks'] != null) {
      final stocks = json['stocks'] as List;
      if (stocks.isNotEmpty) {
        // Prendre le stock de la première branche ou faire la somme
        final totalStock = stocks.fold<int>(0, (sum, item) {
          if (item is Map<String, dynamic>) {
            final stock = item['stock'] as num?;
            return sum + (stock?.toInt() ?? 0);
          }
          return sum;
        });
        return totalStock;
      }
    }

    // Fallback: lire le champ stock à la racine
    return (json['stock'] as num?)?.toInt() ?? 0;
  }

  Product toEntity() => Product(
    id: id,
    name: name,
    price: price,
    costPrice: costPrice,
    stock: stock,
    sku: sku,
    barcode: barcode,
    isArchived: isArchived,
    branchId: branchId,
    companyId: companyId,
    categoryId: categoryId,
    categoryName: categoryName,
    trackStock: trackStock,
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
