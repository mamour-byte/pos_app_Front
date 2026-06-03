import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../entities/product_category.dart';
import '../../repositories/product_category_repository.dart';

class CreateCategory {
  final ProductCategoryRepository repository;

  CreateCategory(this.repository);

  Future<Either<Failure, ProductCategory>> call(String name) {
    return repository.createCategory(name);
  }
}
