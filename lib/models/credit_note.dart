import 'sale.dart';

class CreditNote {
  final String id;
  final String number;
  final String originalSaleId;
  final String companyId;
  final String branchId;
  final String issuedById;
  final String reason;
  final double totalAmount;
  final double remainingAmount;
  final String status;
  final List<CreditNoteItem> items;
  final Sale? usedOnSale;
  final DateTime createdAt;

  CreditNote({
    required this.id,
    required this.number,
    required this.originalSaleId,
    required this.companyId,
    required this.branchId,
    required this.issuedById,
    required this.reason,
    required this.totalAmount,
    required this.remainingAmount,
    required this.status,
    required this.items,
    this.usedOnSale,
    required this.createdAt,
  });

  factory CreditNote.fromJson(Map<String, dynamic> json) {
    return CreditNote(
      id: json['id'] as String,
      number: json['number'] as String,
      originalSaleId: json['originalSaleId'] as String,
      companyId: json['companyId'] as String,
      branchId: json['branchId'] as String,
      issuedById: json['issuedById'] as String,
      reason: json['reason'] as String,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      remainingAmount: (json['remainingAmount'] as num).toDouble(),
      status: json['status'] as String,
      items: (json['items'] as List<dynamic>)
          .map((item) => CreditNoteItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      usedOnSale: json['usedOnSale'] != null
          ? Sale.fromJson(json['usedOnSale'] as Map<String, dynamic>)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'originalSaleId': originalSaleId,
      'companyId': companyId,
      'branchId': branchId,
      'issuedById': issuedById,
      'reason': reason,
      'totalAmount': totalAmount,
      'remainingAmount': remainingAmount,
      'status': status,
      'items': items.map((item) => item.toJson()).toList(),
      if (usedOnSale != null) 'usedOnSale': usedOnSale!.toJson(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  bool get isOpen => status == 'OPEN';
  bool get isUsed => status == 'USED';
  bool get isCancelled => status == 'CANCELLED';
}

class CreditNoteItem {
  final String id;
  final String creditNoteId;
  final String productId;
  final Product product;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  CreditNoteItem({
    required this.id,
    required this.creditNoteId,
    required this.productId,
    required this.product,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory CreditNoteItem.fromJson(Map<String, dynamic> json) {
    return CreditNoteItem(
      id: json['id'] as String,
      creditNoteId: json['creditNoteId'] as String,
      productId: json['productId'] as String,
      product: Product.fromJson(json['product'] as Map<String, dynamic>),
      quantity: json['quantity'] as int,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      totalPrice: (json['totalPrice'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'creditNoteId': creditNoteId,
      'productId': productId,
      'product': product.toJson(),
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalPrice': totalPrice,
    };
  }
}

// Modèle pour la création d'un avoir
class CreateCreditNoteRequest {
  final String reason;
  final List<CreditNoteItemRequest> items;

  CreateCreditNoteRequest({required this.reason, required this.items});

  Map<String, dynamic> toJson() {
    return {
      'reason': reason,
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}

class CreditNoteItemRequest {
  final String productId;
  final int quantity;

  CreditNoteItemRequest({required this.productId, required this.quantity});

  Map<String, dynamic> toJson() {
    return {'productId': productId, 'quantity': quantity};
  }
}

// Modèle pour la réponse paginée
class CreditNotesResponse {
  final List<CreditNote> data;
  final CreditNotesMeta meta;

  CreditNotesResponse({required this.data, required this.meta});

  factory CreditNotesResponse.fromJson(Map<String, dynamic> json) {
    return CreditNotesResponse(
      data: (json['data'] as List<dynamic>)
          .map((item) => CreditNote.fromJson(item as Map<String, dynamic>))
          .toList(),
      meta: CreditNotesMeta.fromJson(json['meta'] as Map<String, dynamic>),
    );
  }
}

class CreditNotesMeta {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  CreditNotesMeta({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory CreditNotesMeta.fromJson(Map<String, dynamic> json) {
    return CreditNotesMeta(
      total: json['total'] as int,
      page: json['page'] as int,
      limit: json['limit'] as int,
      totalPages: json['totalPages'] as int,
    );
  }
}
