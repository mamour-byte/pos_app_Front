class Sale {
  final String id;
  final double total;
  final List<SaleItem> products;
  final String companyId;
  final DateTime createdAt;

  Sale({
    required this.id,
    required this.total,
    required this.products,
    required this.companyId,
    required this.createdAt,
  });

  // Getter pour la compatibilité avec votre code existant
  DateTime get date => createdAt;

  factory Sale.fromJson(Map<String, dynamic> json) {
    return Sale(
      id: json['id'] as String,
      total: (json['total'] as num).toDouble(),
      products: ((json['products'] ?? json['items'] ?? []) as List<dynamic>)
          .map((item) => SaleItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      companyId: json['companyId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'total': total,
      'products': products.map((item) => item.toJson()).toList(),
      'companyId': companyId,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class SaleItem {
  final String id;
  final String saleId;
  final String productId;
  final int quantity;
  final double price;
  final Product?
  product; // Optionnel selon si vous incluez les détails du produit

  SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.quantity,
    required this.price,
    this.product,
  });

  // Getter pour le sous-total de cet item
  double get subtotal => quantity * price;

  factory SaleItem.fromJson(Map<String, dynamic> json) {
    return SaleItem(
      id: json['id'] as String,
      saleId: json['saleId'] as String,
      productId: json['productId'] as String,
      quantity: json['quantity'] as int,
      price: (json['price'] as num).toDouble(),
      product: json['product'] != null
          ? Product.fromJson(json['product'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'saleId': saleId,
      'productId': productId,
      'quantity': quantity,
      'price': price,
      if (product != null) 'product': product!.toJson(),
    };
  }
}

class Product {
  final String id;
  final String name;
  final String? description;
  final double price;
  final String? image;
  final String? category;

  Product({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    this.image,
    this.category,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      price: (json['price'] as num).toDouble(),
      image: json['image'] as String?,
      category: json['category'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'image': image,
      'category': category,
    };
  }
}
