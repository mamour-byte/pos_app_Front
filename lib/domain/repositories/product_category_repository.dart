import '../entities/product_category.dart';
import '../../core/error/failures.dart';
import '../../core/utils/either.dart';

abstract class ProductCategoryRepository {
  Future<Either<Failure, List<ProductCategory>>> getCategories();
  Future<Either<Failure, ProductCategory>> createCategory(String name);
  Future<Either<Failure, ProductCategory>> updateCategory(String id, String name);
  Future<Either<Failure, void>> deleteCategory(String id);
}
