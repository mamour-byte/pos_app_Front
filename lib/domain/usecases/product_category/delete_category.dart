import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../repositories/product_category_repository.dart';

class DeleteCategory {
  final ProductCategoryRepository repository;

  DeleteCategory(this.repository);

  Future<Either<Failure, void>> call(String id) {
    return repository.deleteCategory(id);
  }
}
