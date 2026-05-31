import '../../../domain/entities/product.dart';

enum ProductStatus { initial, loading, loaded, error }

class ProductState {
  final ProductStatus status;
  final List<Product> products;
  final int totalCount;
  final String? error;

  const ProductState._({
    required this.status,
    this.products = const [],
    this.totalCount = 0,
    this.error,
  });

  const ProductState.initial() : this._(status: ProductStatus.initial);
  const ProductState.loading() : this._(status: ProductStatus.loading);
  const ProductState.loaded(List<Product> products, {int totalCount = 0})
      : this._(
          status: ProductStatus.loaded,
          products: products,
          totalCount: totalCount,
        );
  const ProductState.error(String message)
      : this._(status: ProductStatus.error, error: message);

  bool get isLoading => status == ProductStatus.loading;
  bool get hasData => status == ProductStatus.loaded;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductState &&
          other.status == status &&
          other.products == products &&
          other.totalCount == totalCount &&
          other.error == error;

  @override
  int get hashCode =>
      status.hashCode ^ products.hashCode ^ totalCount.hashCode ^ error.hashCode;
}
