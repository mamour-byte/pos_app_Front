class Product {
  final String id;
  final String name;
  final double price;
  final double? costPrice;
  final int stock;
  int quantity;
  final bool isActive;
  final String companyId;
  final String? categoryId;
  final bool trackStock;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.costPrice,
    required this.stock,
    required this.isActive,
    required this.companyId,
    this.categoryId,
    this.trackStock = false,
    this.quantity = 1,
    required this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      name: json['name'],
      price: (json['price'] as num).toDouble(),
      costPrice: json['costPrice'] != null
          ? (json['costPrice'] as num).toDouble()
          : null,
      stock: _parseStock(json),
      isActive: json['isActive'] ?? true, // fallback en cas de champ manquant
      quantity: (json['quantity'] is int && json['quantity'] != null)
          ? json['quantity'] as int
          : 1,
      companyId: json['companyId'],
      categoryId: json['categoryId'] as String?,
      trackStock: json['trackStock'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'costPrice': costPrice,
      'stock': stock,
      'quantity': quantity,
      'companyId': companyId,
      'categoryId': categoryId,
      'trackStock': trackStock,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Product copyWithQuantity(int quantity) {
    return Product(
      id: id,
      name: name,
      price: price,
      costPrice: costPrice,
      stock: stock,
      companyId: companyId,
      categoryId: categoryId,
      trackStock: trackStock,
      isActive: isActive,
      quantity: quantity,
      createdAt: createdAt,
    );
  }
}
