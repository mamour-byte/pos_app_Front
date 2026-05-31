import '../../domain/entities/sale.dart';

class SaleItemModel {
  final String productId;
  final int quantity;
  final double price;

  const SaleItemModel({
    required this.productId,
    required this.quantity,
    required this.price,
  });

  factory SaleItemModel.fromJson(Map<String, dynamic> json) => SaleItemModel(
        productId: json['productId'] as String,
        quantity: (json['quantity'] as num).toInt(),
        price: (json['price'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'quantity': quantity,
        'price': price,
      };

  SaleItem toEntity() => SaleItem(
        productId: productId,
        quantity: quantity,
        price: price,
      );

  static SaleItemModel fromEntity(SaleItem e) => SaleItemModel(
        productId: e.productId,
        quantity: e.quantity,
        price: e.price,
      );
}

class SaleModel {
  final String id;
  final List<SaleItemModel> items;
  final double total;
  final String paymentMethod;
  final String? paymentReference;
  final String companyId;
  final String? branchId;
  final String? offlineId;
  final DateTime createdAt;

  const SaleModel({
    required this.id,
    required this.items,
    required this.total,
    required this.paymentMethod,
    this.paymentReference,
    required this.companyId,
    this.branchId,
    this.offlineId,
    required this.createdAt,
  });

  factory SaleModel.fromJson(Map<String, dynamic> json) => SaleModel(
        id: json['id'] as String,
        items: ((json['items'] ?? json['products'] ?? []) as List<dynamic>)
            .map((e) => SaleItemModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: (json['total'] as num).toDouble(),
        paymentMethod: json['paymentMethod'] as String,
        paymentReference: json['paymentReference'] as String?,
        companyId: json['companyId'] as String,
        branchId: json['branchId'] as String?,
        offlineId: json['offlineId'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Sale toEntity() => Sale(
        id: id,
        items: items.map((e) => e.toEntity()).toList(),
        total: total,
        paymentMethod: parsePaymentMethod(paymentMethod),
        paymentReference: paymentReference,
        companyId: companyId,
        branchId: branchId,
        offlineId: offlineId,
        createdAt: createdAt,
      );

  static PaymentMethod parsePaymentMethod(String value) {
    switch (value.toUpperCase()) {
      case 'WAVE':
        return PaymentMethod.wave;
      case 'ORANGE_MONEY':
        return PaymentMethod.orangeMoney;
      case 'CARD':
        return PaymentMethod.card;
      default:
        return PaymentMethod.cash;
    }
  }

  static String paymentMethodToString(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.wave:
        return 'WAVE';
      case PaymentMethod.orangeMoney:
        return 'ORANGE_MONEY';
      case PaymentMethod.card:
        return 'CARD';
      case PaymentMethod.cash:
        return 'CASH';
    }
  }
}
