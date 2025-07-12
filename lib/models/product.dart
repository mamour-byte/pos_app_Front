class Product {
  final String id;
  final String name;
  final double price;
  final int stock;
  int quantity;
  final String companyId;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.companyId,
    this.quantity = 1,
    required this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {

    return Product(
      id: json['id'],
      name: json['name'],
      price: (json['price'] as num).toDouble(),
      stock: json['stock'],
      quantity: (json['quantity'] is int && json['quantity'] != null)
          ? json['quantity'] as int
          : 1,
      companyId: json['companyId'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }


  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'stock': stock,
      'quantity': quantity,
      'companyId': companyId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Product copyWithQuantity(int quantity) {
    return Product(
      id: id,
      name: name,
      price: price,
      stock: stock,
      companyId: companyId,
      quantity: quantity,
      createdAt: createdAt,
    );
  }

}
