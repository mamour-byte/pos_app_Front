import '../../../domain/entities/product_category.dart';

enum ProductCategoryStatus { initial, loading, loaded, error }

class ProductCategoryState {
  final ProductCategoryStatus status;
  final List<ProductCategory> categories;
  final String? error;

  const ProductCategoryState._({
    required this.status,
    this.categories = const [],
    this.error,
  });

  const ProductCategoryState.initial() : this._(status: ProductCategoryStatus.initial);
  const ProductCategoryState.loading() : this._(status: ProductCategoryStatus.loading);
  const ProductCategoryState.loaded(List<ProductCategory> categories)
      : this._(
          status: ProductCategoryStatus.loaded,
          categories: categories,
        );
  const ProductCategoryState.error(String message)
      : this._(status: ProductCategoryStatus.error, error: message);

  bool get isLoading => status == ProductCategoryStatus.loading;
  bool get hasData => status == ProductCategoryStatus.loaded;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductCategoryState &&
          other.status == status &&
          other.categories == categories &&
          other.error == error;

  @override
  int get hashCode =>
      status.hashCode ^ categories.hashCode ^ error.hashCode;
}
