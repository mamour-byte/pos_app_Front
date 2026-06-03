import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../entities/product_category.dart';
import '../../repositories/product_category_repository.dart';

class UpdateCategory {
  final ProductCategoryRepository repository;

  UpdateCategory(this.repository);

  Future<Either<Failure, ProductCategory>> call(String id, String name) {
    return repository.updateCategory(id, name);
  }
}
