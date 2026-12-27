import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/repositories/product_repository.dart';
import 'product_state.dart';

class ProductNotifier extends StateNotifier<ProductState> {
  final ProductRepository _repository;

  ProductNotifier(this._repository) : super(const ProductState.initial());

  Future<void> loadProducts() async {
    state = const ProductState.loading();
    final results = await Future.wait([
      _repository.getProducts(),
      _repository.getProductCount(),
    ]);

    final productsResult = results[0] as dynamic;
    final countResult = results[1] as dynamic;

    productsResult.fold(
      (failure) => state = ProductState.error(failure.message),
      (products) {
        final count = countResult.fold((_) => 0, (c) => c as int);
        state = ProductState.loaded(
          products as List<Product>,
          totalCount: count,
        );
      },
    );
  }

  Future<Product?> createProduct({
    required String name,
    required double price,
    double? costPrice,
    int? stock,
    String? sku,
    String? barcode,
    String? branchId,
    String? categoryId,
    bool? trackStock,
  }) async {
    final result = await _repository.createProduct(
      name: name,
      price: price,
      costPrice: costPrice,
      stock: stock,
      sku: sku,
      barcode: barcode,
      branchId: branchId,
      categoryId: categoryId,
      trackStock: trackStock,
    );
    return result.fold((_) => null, (product) {
      if (state.hasData) {
        state = ProductState.loaded([
          product,
          ...state.products,
        ], totalCount: state.totalCount + 1);
      }
      return product;
    });
  }

  Future<bool> updateProduct(Product product) async {
    final result = await _repository.updateProduct(product);
    return result.fold((_) => false, (updated) {
      state = ProductState.loaded(
        state.products.map((p) => p.id == updated.id ? updated : p).toList(),
        totalCount: state.totalCount,
      );
      return true;
    });
  }

  Future<bool> archiveProduct(String productId) async {
    final result = await _repository.archiveProduct(productId);
    return result.fold((_) => false, (_) {
      state = ProductState.loaded(
        state.products.where((p) => p.id != productId).toList(),
        totalCount: state.totalCount - 1,
      );
      return true;
    });
  }

  Future<bool> adjustStock({
    required String productId,
    required String branchId,
    required int quantity,
    required String type,
    String? description,
  }) async {
    final result = await _repository.adjustStock(
      productId: productId,
      branchId: branchId,
      quantity: quantity,
      type: type,
      description: description,
    );
    if (result.isRight) await loadProducts();
    return result.isRight;
  }
}
