import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/usecases/product_category/create_category.dart';
import '../../../domain/usecases/product_category/delete_category.dart';
import '../../../domain/usecases/product_category/get_categories.dart';
import '../../../domain/usecases/product_category/update_category.dart';
import 'product_category_state.dart';

class ProductCategoryNotifier extends StateNotifier<ProductCategoryState> {
  final GetCategories _getCategories;
  final CreateCategory _createCategory;
  final UpdateCategory _updateCategory;
  final DeleteCategory _deleteCategory;

  ProductCategoryNotifier(
    this._getCategories,
    this._createCategory,
    this._updateCategory,
    this._deleteCategory,
  ) : super(const ProductCategoryState.initial());

  Future<void> loadCategories() async {
    state = const ProductCategoryState.loading();
    final result = await _getCategories();
    result.fold(
      (failure) => state = ProductCategoryState.error(failure.message),
      (categories) => state = ProductCategoryState.loaded(categories),
    );
  }

  Future<bool> createCategory(String name) async {
    final result = await _createCategory(name);
    return result.fold((failure) => false, (category) {
      if (state.hasData) {
        state = ProductCategoryState.loaded([...state.categories, category]);
      }
      return true;
    });
  }

  Future<bool> updateCategory(String id, String name) async {
    final result = await _updateCategory(id, name);
    return result.fold((failure) => false, (updated) {
      if (state.hasData) {
        state = ProductCategoryState.loaded(
          state.categories
              .map((c) => c.id == updated.id ? updated : c)
              .toList(),
        );
      }
      return true;
    });
  }

  Future<bool> deleteCategory(String id) async {
    final result = await _deleteCategory(id);
    return result.fold((failure) => false, (_) {
      if (state.hasData) {
        state = ProductCategoryState.loaded(
          state.categories.where((c) => c.id != id).toList(),
        );
      }
      return true;
    });
  }
}
