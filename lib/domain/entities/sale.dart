enum PaymentMethod { cash, wave, orangeMoney, card }

class Sale {
  final String id;
  final List<SaleItem> items;
  final double total;
  final PaymentMethod paymentMethod;
  final String? paymentReference;
  final String companyId;
  final String? branchId;
  final String? offlineId;
  final DateTime createdAt;

  const Sale({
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

  int get totalItems => items.fold(0, (s, i) => s + i.quantity);
  String get formattedTotal => '${total.toStringAsFixed(0)} FCFA';

  Sale copyWith({
    String? id,
    List<SaleItem>? items,
    double? total,
    PaymentMethod? paymentMethod,
    String? paymentReference,
    String? companyId,
    String? branchId,
    String? offlineId,
    DateTime? createdAt,
  }) {
    return Sale(
      id:               id               ?? this.id,
      items:            items            ?? this.items,
      total:            total            ?? this.total,
      paymentMethod:    paymentMethod    ?? this.paymentMethod,
      paymentReference: paymentReference ?? this.paymentReference,
      companyId:        companyId        ?? this.companyId,
      branchId:         branchId         ?? this.branchId,
      offlineId:        offlineId        ?? this.offlineId,
      createdAt:        createdAt        ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Sale && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Sale(id: $id, total: $total, items: ${items.length})';
}

class SaleItem {
  final String productId;
  final int quantity;
  final double price;

  const SaleItem({
    required this.productId,
    required this.quantity,
    required this.price,
  });

  double get subtotal => quantity * price;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SaleItem && other.productId == productId && other.quantity == quantity);

  @override
  int get hashCode => productId.hashCode ^ quantity.hashCode;
}